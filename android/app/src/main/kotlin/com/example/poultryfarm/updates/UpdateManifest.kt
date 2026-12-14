package com.example.poultryfarm.updates

import java.net.URI

data class ApkIdentity(val packageName: String, val versionCode: Long, val minSdk: Int, val signers: Set<String>)

data class UpdateManifest(
    val versionCode: Long,
    val versionName: String,
    val apkUrl: URI,
    val sha256: String,
    val sizeBytes: Long,
) {
    init {
        require(versionCode > 0 && versionName.isNotBlank() && versionName.length <= 80)
        requireHttps(apkUrl)
        require(sha256.matches(Regex("[a-fA-F0-9]{64}")))
        require(sizeBytes in 1..MAX_APK_BYTES)
    }

    fun verifyIdentity(installed: ApkIdentity, archive: ApkIdentity, androidSdk: Int) {
        require(archive.packageName == installed.packageName) { "Wrong application ID" }
        require(archive.versionCode == versionCode && archive.versionCode > installed.versionCode) { "Wrong version" }
        require(archive.minSdk <= androidSdk) { "Unsupported Android version" }
        require(archive.signers.isNotEmpty() && archive.signers == installed.signers) { "Wrong signing certificate" }
    }

    companion object {
        const val MAX_APK_BYTES = 512L * 1024 * 1024

        fun requireHttps(uri: URI) {
            require(uri.scheme.equals("https", ignoreCase = true) && !uri.host.isNullOrBlank())
            require(uri.userInfo == null && uri.fragment == null)
        }
    }
}
