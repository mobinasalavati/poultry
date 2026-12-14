package com.example.poultryfarm.updates

import java.io.ByteArrayInputStream
import java.io.File
import java.net.HttpURLConnection
import java.net.URI
import java.nio.file.Files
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

    private fun response(uri: URI, bytes: ByteArray, code: Int = 200, location: String? = null) = object : HttpURLConnection(uri.toURL()) {
        override fun connect() {}
        override fun disconnect() {}
        override fun usingProxy() = false
        override fun getResponseCode() = code
        override fun getHeaderField(name: String?) = if (name == "Location") location else null
        override fun getInputStream() = ByteArrayInputStream(bytes)
    }
}
