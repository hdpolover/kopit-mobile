package com.hendracodes.kopit

import android.content.Intent
import android.provider.Settings
import android.view.inputmethod.InputMethodManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val imeSetupChannel = "com.hendracodes.kopit/ime_setup"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, imeSetupChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isImeEnabled" -> result.success(isImeEnabled())
                    "isImeSelected" -> result.success(isImeSelected())
                    "openImeSettings" -> {
                        startActivity(
                            Intent(Settings.ACTION_INPUT_METHOD_SETTINGS)
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        )
                        result.success(true)
                    }
                    "showImePicker" -> {
                        inputMethodManager().showInputMethodPicker()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun inputMethodManager(): InputMethodManager =
        getSystemService(InputMethodManager::class.java)!!

    /** True once the user has ticked our keyboard on in system settings. */
    private fun isImeEnabled(): Boolean =
        inputMethodManager().enabledInputMethodList.any { it.packageName == packageName }

    /** True when our keyboard is the currently active input method. */
    private fun isImeSelected(): Boolean {
        val current = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.DEFAULT_INPUT_METHOD,
        )
        return current?.startsWith("$packageName/") == true
    }
}
