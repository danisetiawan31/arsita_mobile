package net.rsupdrsitanala.arsita

import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "net.rsupdrsitanala.arsita/device_signals"
        private const val METHOD_GET_DEVICE_SIGNALS = "getDeviceSignals"
        private const val METHOD_GET_ANDROID_ID = "getAndroidId"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    METHOD_GET_DEVICE_SIGNALS -> result.success(readDeviceSignals())
                    METHOD_GET_ANDROID_ID -> result.success(readAndroidId())
                    else -> result.notImplemented()
                }
            }
    }

    private fun readAndroidId(): String? {
        return try {
            Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID)
        } catch (_: Exception) {
            null
        }
    }

    private fun readDeviceSignals(): Map<String, Any?> {
        return mapOf(
            "developerOptions" to readGlobalBool(Settings.Global.DEVELOPMENT_SETTINGS_ENABLED),
            "adbEnabled" to readGlobalBool(Settings.Global.ADB_ENABLED),
            "mockLocationSwitch" to readMockLocationSwitch(),
            "sdkInt" to Build.VERSION.SDK_INT,
        )
    }

    private fun readGlobalBool(key: String): Boolean? {
        val value = try {
            Settings.Global.getInt(contentResolver, key, -1)
        } catch (_: Exception) {
            -1
        }
        return when (value) {
            1 -> true
            // On Android 17 (API 37+), ordinary apps may always receive 0; report as unknown.
            0 -> if (Build.VERSION.SDK_INT >= 37) null else false
            else -> null
        }
    }

    private fun readMockLocationSwitch(): Boolean? {
        // ALLOW_MOCK_LOCATION is only meaningful on Android 5.x (API 21-22).
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            return null
        }
        val value = try {
            @Suppress("DEPRECATION")
            Settings.Secure.getInt(contentResolver, Settings.Secure.ALLOW_MOCK_LOCATION, -1)
        } catch (_: Exception) {
            -1
        }
        return when (value) {
            1 -> true
            0 -> false
            else -> null
        }
    }
}
