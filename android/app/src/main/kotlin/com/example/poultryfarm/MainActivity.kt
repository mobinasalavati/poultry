package com.example.poultryfarm

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import com.example.poultryfarm.updates.UpdateBridge

class MainActivity : FlutterActivity() {
    private var updateBridge: UpdateBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        updateBridge = UpdateBridge(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        updateBridge?.dispose()
        updateBridge = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
