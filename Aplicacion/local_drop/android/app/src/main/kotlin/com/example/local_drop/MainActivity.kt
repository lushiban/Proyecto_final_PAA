package com.example.local_drop

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var discovery: NsdBridge? = null
    private var secureStorage: SecureRecoveryBridge? = null
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        discovery = NsdBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        secureStorage = SecureRecoveryBridge(this, flutterEngine.dartExecutor.binaryMessenger)
    }
    override fun onResume() { super.onResume(); discovery?.resume() }
    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        discovery?.permissionResult(requestCode)
    }
    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        discovery?.close(); discovery = null
        secureStorage?.close(); secureStorage = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
