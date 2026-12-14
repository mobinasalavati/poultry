package com.example.poultryfarm.updates

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class UpdateBridge(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "ir.joojeh/app_updates")
    private val executor = Executors.newSingleThreadExecutor()
    private val updater = AppUpdater(activity.applicationContext)

    init {
        channel.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "configure" -> {
                        updater.configure(call.argument<String>("manifestUrl")?.trim() ?: "")
                        result.success(updater.status())
                    }
                    "status" -> result.success(updater.status())
                    "check" -> {
                        UpdateJobService.checkNow(activity, call.argument<Boolean>("force") ?: true)
                        result.success(updater.status())
                    }
                    "install" -> install(result)
                    else -> result.notImplemented()
                }
            } catch (_: Exception) { result.error("update_failed", "Update operation failed", null) }
        }
    }

    private fun install(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= 26 && !activity.packageManager.canRequestPackageInstalls()) {
            activity.startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${activity.packageName}")))
            result.success("permissionRequired")
            return
        }
        executor.execute {
            try {
                val file = updater.verifiedFile()
                activity.runOnUiThread {
                    if (activity.isFinishing || activity.isDestroyed) {
                        result.error("update_failed", "Activity closed", null)
                    } else {
                        try {
                            val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.updates", file)
                            activity.startActivity(Intent(Intent.ACTION_VIEW).setDataAndType(uri, "application/vnd.android.package-archive")
                                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
                            result.success("installerOpened")
                        } catch (_: Exception) { result.error("update_failed", "Cannot open installer", null) }
                    }
                }
            } catch (_: Exception) {
                activity.runOnUiThread { result.error("update_failed", "Update verification failed", null) }
            }
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        executor.shutdownNow()
    }
}
