package com.example.poultryfarm.updates

import java.io.ByteArrayInputStream
import java.io.File
import java.net.HttpURLConnection
import java.net.URI
import java.nio.file.Files
import java.security.cert.CertificateException
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate
import javax.net.ssl.HttpsURLConnection
import org.junit.Assert.*
import org.junit.Test

class UpdatePolicyTest {
    private val digest = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
    private fun manifest(size: Long = 3, hash: String = digest) = UpdateManifest(
        2, "1.0.1", URI("https://updates.example/app.apk"), hash, size,
    )

    @Test fun rejectsUnsafeManifestValues() {
        for (url in listOf("http://example.com/a.apk", "https://user:pass@example.com/a.apk", "file:///a.apk")) {
            assertThrows(IllegalArgumentException::class.java) {
                UpdateManifest(2, "1.0.1", URI(url), digest, 3)
            }
        }
        assertThrows(IllegalArgumentException::class.java) { manifest(0) }
        assertThrows(IllegalArgumentException::class.java) { manifest(513L * 1024 * 1024) }
        assertThrows(IllegalArgumentException::class.java) { manifest(hash = "bad") }
    }

    @Test fun verifiedDownloadBecomesReadyOnlyAfterVerification() {
        val directory = Files.createTempDirectory("updater-test").toFile()
        try {
            val target = File(directory, "update.apk")
            var verified = false
            val downloader = UpdateDownloader(
                open = { response(it, "abc".toByteArray()) },
                verify = { file, _ -> assertEquals("abc", file.readText()); verified = true },
            )
            downloader.download(manifest(), target)
            assertTrue(verified)
            assertEquals("abc", target.readText())
            assertFalse(File(directory, "update.apk.part").exists())
        } finally { directory.deleteRecursively() }
    }

    @Test fun corruptTruncatedOrOversizedDownloadsNeverReplaceReadyFile() {
        for (body in listOf("abd", "ab", "abcd")) {
            val directory = Files.createTempDirectory("updater-test").toFile()
            try {
                val target = File(directory, "update.apk").apply { writeText("previous") }
                val downloader = UpdateDownloader(open = { response(it, body.toByteArray()) }, verify = { _, _ -> fail("Invalid bytes reached APK verification") })
                assertThrows(Exception::class.java) { downloader.download(manifest(), target) }
                assertEquals("previous", target.readText())
                assertFalse(File(directory, "update.apk.part").exists())
            } finally { directory.deleteRecursively() }
        }
    }

    @Test fun certificateFailureAndCancellationNeverPublishDownload() {
        val directory = Files.createTempDirectory("updater-test").toFile()
        try {
            val target = File(directory, "update.apk")
            val downloader = UpdateDownloader(open = { response(it, "abc".toByteArray()) }, verify = { _, _ -> error("Wrong signer") })
            assertThrows(Exception::class.java) { downloader.download(manifest(), target) }
            assertFalse(target.exists())
            assertThrows(Exception::class.java) { downloader.download(manifest(), target, cancelled = { true }) }
            assertFalse(target.exists())
            assertFalse(File(directory, "update.apk.part").exists())
        } finally { directory.deleteRecursively() }
    }

    @Test fun refusesHttpsDowngradeRedirect() {
        val downloader = UpdateDownloader(open = { response(it, byteArrayOf(), 302, "http://updates.example/app.apk") }, verify = { _, _ -> })
        assertThrows(IllegalArgumentException::class.java) {
            downloader.readManifest(URI("https://updates.example/latest.json"))
        }
    }

    @Test fun acceptsOnlyNewerSameAppSameSignerAndCompatibleAndroid() {
        val installed = ApkIdentity("ir.joojeh", 1, 24, setOf("production"))
        val valid = ApkIdentity("ir.joojeh", 2, 24, setOf("production"))
        manifest().verifyIdentity(installed, valid, 30)
        for (archive in listOf(
            valid.copy(packageName = "another.app"),
            valid.copy(signers = setOf("attacker")),
            valid.copy(signers = emptySet()),
            valid.copy(versionCode = 1),
            valid.copy(versionCode = 3),
            valid.copy(minSdk = 31),
        )) {
            assertThrows(IllegalArgumentException::class.java) { manifest().verifyIdentity(installed, archive, 30) }
        }
    }

    @Test fun rejectsOversizedManifestAndRedirectLoops() {
        val oversized = UpdateDownloader(open = { response(it, ByteArray(64 * 1024 + 1)) }, verify = { _, _ -> })
        assertThrows(IllegalArgumentException::class.java) { oversized.readManifest(URI("https://updates.example/latest.json")) }
        var requests = 0
        val looping = UpdateDownloader(open = { requests++; response(it, byteArrayOf(), 302, "/latest.json") }, verify = { _, _ -> })
        assertThrows(Exception::class.java) { looping.readManifest(URI("https://updates.example/latest.json")) }
        assertEquals(6, requests)
    }

    @Test fun networkFailureRemovesAnAbandonedPartialFile() {
        val directory = Files.createTempDirectory("updater-test").toFile()
        try {
            val target = File(directory, "update.apk")
            File(directory, "update.apk.part").writeText("incomplete")
            val downloader = UpdateDownloader(open = { throw java.io.IOException("Offline") }, verify = { _, _ -> })
            assertThrows(Exception::class.java) { downloader.download(manifest(), target) }
            assertFalse(target.exists())
            assertFalse(File(directory, "update.apk.part").exists())
        } finally { directory.deleteRecursively() }
    }

    @Test fun pinnedTrustManagerAcceptsOnlyConfiguredCertificate() {
        val factory = CertificateFactory.getInstance("X.509")
        val certA = factory.generateCertificate(ByteArrayInputStream(TEST_CERT_A_PEM.toByteArray())) as X509Certificate
        val certB = factory.generateCertificate(ByteArrayInputStream(TEST_CERT_B_PEM.toByteArray())) as X509Certificate

        val trustManager = PinnedTls.trustManagerForCertificate(ByteArrayInputStream(TEST_CERT_A_PEM.toByteArray()))
        trustManager.checkServerTrusted(arrayOf(certA), "RSA")

        assertThrows(CertificateException::class.java) {
            trustManager.checkServerTrusted(arrayOf(certB), "RSA")
        }
    }

    @Test fun openConnectionAppliesPinnedSocketFactoryToHttps() {
        val factory = PinnedTls.sslSocketFactoryForCertificate(ByteArrayInputStream(TEST_CERT_A_PEM.toByteArray()))
        val connection = PinnedTls.openConnection(URI("https://10.88.162.42/latest.json"), factory) as HttpsURLConnection
        try {
            assertSame(factory, connection.sslSocketFactory)
        } finally {
            connection.disconnect()
        }
    }

    @Test fun checkCooldownAllowsQuickRetryAfterErrorButThrottlesSuccess() {
        val now = 1_000_000L
        assertFalse(AppUpdater.shouldAllowCheck(now, now - 60_000L, "upToDate", force = false))
        assertTrue(AppUpdater.shouldAllowCheck(now, now - 15 * 60_000L, "upToDate", force = false))
        assertFalse(AppUpdater.shouldAllowCheck(now, now - 4_000L, "error", force = false))
        assertTrue(AppUpdater.shouldAllowCheck(now, now - 5_000L, "error", force = false))
        assertTrue(AppUpdater.shouldAllowCheck(now, now - 100L, "upToDate", force = true))
    }

    private fun response(uri: URI, bytes: ByteArray, code: Int = 200, location: String? = null) = object : HttpURLConnection(uri.toURL()) {
        override fun connect() {}
        override fun disconnect() {}
        override fun usingProxy() = false
        override fun getResponseCode() = code
        override fun getHeaderField(name: String?) = if (name == "Location") location else null
        override fun getInputStream() = ByteArrayInputStream(bytes)
    }

    companion object {
        // Public-only test X.509 certificates (no private keys).
        private val TEST_CERT_A_PEM = """
            -----BEGIN CERTIFICATE-----
            MIICuTCCAaGgAwIBAgIICRO5A5ddOXAwDQYJKoZIhvcNAQELBQAwETEPMA0GA1UEAxMGdGVzdC1h
            MCAXDTIwMDEwMTAwMDAwMFoYDzIwNzUwMTAxMDAwMDAwWjARMQ8wDQYDVQQDEwZ0ZXN0LWEwggEi
            MA0GCSqGSIb3DQEBAQUAA4IBDwAwggEKAoIBAQCkr//I2iM2hSg8bG5lp38wxQTBKZwoa09pvQyt
            6zDSvmeQYbtdrwU4WpcjbKMB/lZGXZ8na/LNLUhp46mMIU7UHxxgdbVvFTAtnUqOkykoA6DSoIPG
            ug5eTyeF4qPJre7//NNfmvrYJ+x2e1AYyyzaq9D2SZnxFAEinUs2HS9w+0RJUb3hO5GhgjWZ0vtd
            ucje6P6UGcFv50zVXISoC0EP1CHnogecO8lKXwGM15lLLLb7G3qGdZcRvprCKxJdBADOIYhk4Qpr
            vCkw1GlyJpYF5Dppvi8J1B9KmUF++qIDathZPVgW9GIxWwtx7kd/cCj29MuxONu+GwsVi35C0oVh
            AgMBAAGjEzARMA8GA1UdEQQIMAaHBApYoiowDQYJKoZIhvcNAQELBQADggEBAJz2xr/NV3aRtgJV
            oLzULjZHIgJZ9WK274/xW6fxl0opR7EwCW12OetmECergVbI9Bnromt8ivS60XL9dzrppVp0jpZT
            EPlQgN5Wmaau958UxQmhiMSWkyVswQavcLZLIRx2nP25D6MIaz8Rht55WbjnxmP2q9c6YAIf3pen
            YWeBQfdVcDcBqHWP9evLA2RYcRPB0ZL3htGmSVP8x9Ccy9vSCUPE+tbXkFz62v3snv5lgn8Ws+Ap
            0a6Y1f7jwIUKjNmYlFCpjg+cv9yNlzCQD7+V+UI2SDv+DMqOHq09kTgyI1SxDBADhUjFsWbjUyaS
            SH4umNesmVu0rPzDSDuc0T8=
            -----END CERTIFICATE-----
        """.trimIndent()

        private val TEST_CERT_B_PEM = """
            -----BEGIN CERTIFICATE-----
            MIICuTCCAaGgAwIBAgIIIqKgL8Yknp0wDQYJKoZIhvcNAQELBQAwETEPMA0GA1UEAxMGdGVzdC1i
            MCAXDTIwMDEwMTAwMDAwMFoYDzIwNzUwMTAxMDAwMDAwWjARMQ8wDQYDVQQDEwZ0ZXN0LWIwggEi
            MA0GCSqGSIb3DQEBAQUAA4IBDwAwggEKAoIBAQDGOstBf5zrNNWkLQeY+x15tjFo0bnkCUHOaiW5
            imB15fqz6WzA8rcST+9ThxWsAEptxFkMsGSC4mWM15K2/0AfJ8BQs4pefHkEUCS8Co1W6Ghw7cIf
            FVqVyXB+QGikKQnRMPQVUodQ8F5rcjjAkjMO12/K8CzQMRMgJhzjN8FGHPcab53sQxUxZiQwaGOu
            ZajGjlK8xVCIj/Rdf56EWCsEm0dC31wYAmTS0sq8kbnrDbUSwSKcS7FF6EIATog4jeBcPQPmx1ta
            HddW7CIxqcOh48lobvtRDu+hrTON/2TwIOJdtAW/PkSLZH3CP+oxJW9O7Ogz1vq8CZl3ZqNESsYZ
            AgMBAAGjEzARMA8GA1UdEQQIMAaHBApYoiowDQYJKoZIhvcNAQELBQADggEBAJAfjqGCoHix+H/0
            Z5GxdTP4If2vmVk612JdnNTEnECXNMzx7opVZQMtER+sJSHad8z50sgovo7MuTiwnZDiD4Bhp1KX
            Z9s2tZgt2U/l+gxdueT6sPYXacqybWDxRVUz9H6JH2f1Z2wfoTtyJNM6GAPIyqxwpn0ZtQP96v3C
            wMKqpxvkQW/rRnMD/v8zHsQJBhFNMNfn2Z3f3akK00jRmQ3bv8TUMF0HccXq8TD7hkgGF++nyFRE
            nB1LI54Mw8HVZhw1ASFxjeCfcah4jsJfpDyPWgESjyOh8uDPIQAWAQ7HictUQ6qoVitNs6HlCGEX
            beXAJkJDsvblw0xQ1HbI0+A=
            -----END CERTIFICATE-----
        """.trimIndent()
    }
}
