package com.example.poultryfarm.updates

import android.content.Context
import org.json.JSONObject
import java.io.File
import java.net.URI
import java.security.MessageDigest
import java.util.concurrent.locks.ReentrantLock

/** The updater never reads the farm database or authentication material. */
class AppUpdater(private val context: Context) {
    private val preferences = context.getSharedPreferences("app_updates", Context.MODE_PRIVATE)
    private val verifier = ApkVerifier(context)
    private val directory = File(context.filesDir, "updates").apply { mkdirs() }

    fun configuredUrl(): String = preferences.getString("manifestUrl", "") ?: ""

    fun shouldCheck(force: Boolean): Boolean {
        if (configuredUrl().isEmpty() || readyManifest() != null) return false
        if (force) preferences.edit().putInt("failures", 0).apply()
        return shouldAllowCheck(
            nowMs = System.currentTimeMillis(),
            lastAttemptMs = preferences.getLong("lastAttempt", 0),
            lastState = preferences.getString("state", "waiting"),
            force = force,
        )
    }

    fun configure(url: String) {
        synchronized(configurationLock) {
            if (url.isNotEmpty()) UpdateManifest.requireHttps(URI(url))
            if (url != configuredUrl()) {
                UpdateJobService.cancel(context)
                preferences.edit().clear().putString("manifestUrl", url)
                    .putString("state", if (url.isEmpty()) "disabled" else "waiting").commit()
            }
            if (url.isEmpty()) UpdateJobService.cancel(context) else UpdateJobService.schedule(context)
        }
    }

    fun status(): Map<String, Any?> {
        val ready = readyManifest()
        val state = if (configuredUrl().isEmpty()) "disabled"
            else if (ready != null) "ready"
            else (preferences.getString("state", "waiting") ?: "waiting").let {
                if (it in listOf("checking", "downloading") && !lock.isLocked) "waiting" else it
            }
        return mapOf(
            "state" to state,
            "versionName" to (ready?.versionName ?: preferences.getString("versionName", null)),
            "downloadedBytes" to preferences.getLong("downloadedBytes", 0),
            "totalBytes" to preferences.getLong("totalBytes", 0),
        )
    }

    fun check(cancelled: () -> Boolean): Boolean {
        if (cancelled()) return false
        if (!lock.tryLock()) return true
        val url = configuredUrl()
        if (url.isEmpty()) { lock.unlock(); return false }
        val stopped = { cancelled() || configuredUrl() != url }
        try {
            // A completed update remains available even when offline or the server fails.
            if (readyManifest() != null) return false
            preferences.edit().putLong("lastAttempt", System.currentTimeMillis()).apply()
            directory.listFiles()?.forEach { it.delete() }
            saveState(url, "checking")
            val pinnedSocketFactory = PinnedTls.fromAssetOrNull(context)
            val downloader = UpdateDownloader(
                open = { targetUri -> PinnedTls.openConnection(targetUri, pinnedSocketFactory) },
                verify = verifier::verify,
            )
            if (stopped()) return false
            val raw = downloader.readManifest(URI(url))
            val manifest = parse(raw)
            if (stopped()) return false
            if (manifest.versionCode <= verifier.version(verifier.current())) {
                saveState(url, "upToDate")
                preferences.edit().putInt("failures", 0).apply()
                return false
            }
            saveState(url, "downloading", manifest)
            val target = apkFile(manifest)
            var lastProgress = 0L
            downloader.download(manifest, target, stopped) { bytes ->
                if (bytes - lastProgress >= 1024 * 1024 || bytes == manifest.sizeBytes) {
                    lastProgress = bytes
                    if (!stopped()) preferences.edit().putLong("downloadedBytes", bytes).apply()
                }
            }
            synchronized(configurationLock) {
                if (stopped()) { target.delete(); return false }
                preferences.edit().putString("readyManifest", raw).putString("state", "ready")
                    .putLong("downloadedBytes", manifest.sizeBytes).putInt("failures", 0).commit()
            }
            return false
        } catch (_: Exception) {
            if (stopped()) return false
            saveState(url, "error")
            val failures = preferences.getInt("failures", 0) + 1
            preferences.edit().putInt("failures", failures.coerceAtMost(4)).apply()
            return failures <= 3
        } finally { lock.unlock() }
    }

    fun verifiedFile(): File {
        val manifest = readyManifest() ?: throw IllegalStateException("No update ready")
        val file = apkFile(manifest)
        try {
            require(file.length() == manifest.sizeBytes)
            val digest = MessageDigest.getInstance("SHA-256")
            file.inputStream().use { input ->
                val buffer = ByteArray(64 * 1024)
                while (true) {
                    val count = input.read(buffer)
                    if (count < 0) break
                    digest.update(buffer, 0, count)
                }
            }
            require(digest.digest().joinToString("") { "%02x".format(it) }.equals(manifest.sha256, true))
            verifier.verify(file, manifest)
            return file
        } catch (error: Exception) {
            file.delete()
            preferences.edit().remove("readyManifest").putString("state", "error").commit()
            throw error
        }
    }

    private fun readyManifest(): UpdateManifest? {
        val raw = preferences.getString("readyManifest", null) ?: return null
        return try {
            val manifest = parse(raw)
            if (manifest.versionCode > verifier.version(verifier.current()) && apkFile(manifest).isFile) manifest
            else {
                apkFile(manifest).delete()
                preferences.edit().remove("readyManifest").putString("state", "waiting").apply()
                null
            }
        } catch (_: Exception) {
            preferences.edit().remove("readyManifest").putString("state", "waiting").apply()
            null
        }
    }

    private fun apkFile(manifest: UpdateManifest) = File(directory, "update-${manifest.versionCode}.apk")

    private fun saveState(url: String, state: String, manifest: UpdateManifest? = null) {
        synchronized(configurationLock) {
            if (configuredUrl() != url) return
            preferences.edit().putString("state", state).putString("versionName", manifest?.versionName)
                .putLong("downloadedBytes", 0).putLong("totalBytes", manifest?.sizeBytes ?: 0).apply()
        }
    }

    companion object {
        private const val NORMAL_COOLDOWN_MS = 15L * 60 * 1000
        private const val ERROR_COOLDOWN_MS = 5L * 1000
        private val lock = ReentrantLock()
        private val configurationLock = Any()

        fun shouldAllowCheck(
            nowMs: Long,
            lastAttemptMs: Long,
            lastState: String?,
            force: Boolean,
        ): Boolean {
            if (force) return true
            val cooldown = if (lastState == "error") ERROR_COOLDOWN_MS else NORMAL_COOLDOWN_MS
            return nowMs - lastAttemptMs >= cooldown
        }

        fun parse(raw: String): UpdateManifest {
            val json = JSONObject(raw)
            return UpdateManifest(json.getLong("versionCode"), json.getString("versionName"),
                URI(json.getString("apkUrl")), json.getString("sha256"), json.getLong("sizeBytes"))
        }
    }
}
