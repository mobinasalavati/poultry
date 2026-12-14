package com.example.poultryfarm.updates

import java.io.File
import java.io.IOException
import java.io.ByteArrayOutputStream
import java.net.HttpURLConnection
import java.net.URI
import java.security.MessageDigest

/** Bounded HTTPS transport; never publishes bytes before APK verification. */
class UpdateDownloader(
    private val open: (URI) -> HttpURLConnection = { it.toURL().openConnection() as HttpURLConnection },
    private val verify: (File, UpdateManifest) -> Unit,
) {
    fun readManifest(uri: URI): String {
        val connection = connect(uri)
        try {
            return connection.inputStream.use { input ->
                val output = ByteArrayOutputStream()
                val buffer = ByteArray(4096)
                while (true) {
                    val length = input.read(buffer)
                    if (length < 0) break
                    require(output.size() + length <= 64 * 1024) { "Manifest too large" }
                    output.write(buffer, 0, length)
                }
                output.toString("UTF-8")
            }
        } finally { connection.disconnect() }
    }

    fun download(
        manifest: UpdateManifest,
        target: File,
        cancelled: () -> Boolean = { false },
        progress: (Long) -> Unit = {},
    ) {
        val partial = File(target.parentFile, "${target.name}.part")
        var connection: HttpURLConnection? = null
        try {
            connection = connect(manifest.apkUrl)
            val hash = MessageDigest.getInstance("SHA-256")
            var count = 0L
            connection.inputStream.use { input ->
                partial.outputStream().use { output ->
                    val buffer = ByteArray(64 * 1024)
                    while (true) {
                        if (cancelled() || Thread.currentThread().isInterrupted) throw IOException("Cancelled")
                        val length = input.read(buffer)
                        if (length < 0) break
                        count += length
                        require(count <= manifest.sizeBytes) { "APK exceeds declared size" }
                        hash.update(buffer, 0, length)
                        output.write(buffer, 0, length)
                        progress(count)
                    }
                }
            }
            require(count == manifest.sizeBytes) { "Truncated APK" }
            val digest = hash.digest().joinToString("") { "%02x".format(it) }
            require(digest.equals(manifest.sha256, ignoreCase = true)) { "Wrong APK digest" }
            verify(partial, manifest)
            if (cancelled()) throw IOException("Cancelled")
            if (!partial.renameTo(target)) throw IOException("Cannot publish APK")
        } finally {
            partial.delete()
            connection?.disconnect()
        }
    }

    private fun connect(initial: URI): HttpURLConnection {
        var uri = initial
        repeat(6) {
            UpdateManifest.requireHttps(uri)
            val connection = open(uri)
            try {
                connection.connectTimeout = 15_000
                connection.readTimeout = 30_000
                connection.instanceFollowRedirects = false
                connection.setRequestProperty("Accept-Encoding", "identity")
                val code = connection.responseCode
                if (code == 200) return connection
                if (code in listOf(301, 302, 303, 307, 308)) {
                    val location = connection.getHeaderField("Location") ?: throw IOException("Missing redirect")
                    uri = uri.resolve(location)
                } else {
                    throw IOException("HTTP $code")
                }
            } catch (error: Exception) {
                connection.disconnect()
                throw error
            }
            connection.disconnect()
        }
        throw IOException("Too many redirects")
    }
}
