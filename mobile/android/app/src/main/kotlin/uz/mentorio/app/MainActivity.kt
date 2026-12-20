package uz.mentorio.app

import android.app.UiModeManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // See lib/core/settings/launch_appearance.dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "uz.mentorio.app/appearance")
            .setMethodCallHandler { call, result ->
                if (call.method == "setNightMode") {
                    setNightMode(call.arguments as? String)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    /** Remembered by Android across launches; the splash is drawn in it. */
    private fun setNightMode(mode: String?) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        getSystemService(UiModeManager::class.java).setApplicationNightMode(
            when (mode) {
                "light" -> UiModeManager.MODE_NIGHT_NO
                "dark" -> UiModeManager.MODE_NIGHT_YES
                // For one app this means "follow the phone".
                else -> UiModeManager.MODE_NIGHT_AUTO
            },
        )
    }
}
