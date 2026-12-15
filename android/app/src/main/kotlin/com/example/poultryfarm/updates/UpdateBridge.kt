package com.example.poultryfarm.updates

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.Collections
import java.util.concurrent.Executors

class UpdateBridge(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "ir.joojeh/app_updates")
    private val executor = Executors.newSingleThreadExecutor()
    private val updater = AppUpdater(activity.applicationContext)
    private val connectivityManager =
        activity.applicationContext.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
    private val knownNetworks = Collections.synchronizedSet(HashSet<Network>())
    private val createdAtMs = System.currentTimeMillis()
    private var networkCallback: ConnectivityManager.NetworkCallback? = null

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
        registerConnectivityCallback()
    }

    private fun registerConnectivityCallback() {
        val manager = connectivityManager ?: return
        val request = NetworkRequest.Builder()
            .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
            .removeCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
            .build()
        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                val added = knownNetworks.add(network)
                if (!added) return
                // Startup check is already queued by Flutter's AppUpdates._configure();
                // trigger immediately only when connectivity or VPN comes online afterwards.
                if (System.currentTimeMillis() - createdAtMs < 2_000L) return
                if (updater.configuredUrl().isNotEmpty()) {
                    UpdateJobService.checkNow(activity.applicationContext, force = false)
                }
            }

            override fun onLost(network: Network) {
                knownNetworks.remove(network)
            }
        }
        try {
            manager.registerNetworkCallback(request, callback)
            networkCallback = callback
        } catch (_: Exception) {
            networkCallback = null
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
        networkCallback?.let { callback ->
            try {
                connectivityManager?.unregisterNetworkCallback(callback)
            } catch (_: Exception) {
            }
        }
        networkCallback = null
        knownNetworks.clear()
        channel.setMethodCallHandler(null)
        executor.shutdownNow()
    }
}
