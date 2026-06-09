package com.hendracodes.kopit

import android.inputmethodservice.InputMethodService
import android.view.View
import android.view.ViewGroup
import android.view.inputmethod.InputMethodManager
import android.widget.FrameLayout
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import io.flutter.FlutterInjector
import android.util.Log

class ClipboardInputMethodService : InputMethodService() {
    private var flutterEngine: FlutterEngine? = null
    private var flutterView: FlutterView? = null
    private val ENGINE_ID = "clipboard_keyboard_engine"
    private val CHANNEL = "com.hendracodes.kopit/keyboard"
    private val KEYBOARD_HEIGHT_DP = 280

    override fun onCreate() {
        super.onCreate()
        
        // preload
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(applicationContext)
        loader.ensureInitializationComplete(applicationContext, null)

        // Initialize Flutter Engine if not already cached
        if (FlutterEngineCache.getInstance().get(ENGINE_ID) == null) {
            flutterEngine = FlutterEngine(this)
            
            // Define the entry point function name
            val dartEntrypoint = DartExecutor.DartEntrypoint(
                loader.findAppBundlePath(),
                "keyboardMain" 
            )
            
            flutterEngine?.dartExecutor?.executeDartEntrypoint(dartEntrypoint)
            
            // Setup Method Channel
            flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
                 MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
                     when (call.method) {
                         "commitText" -> {
                             val text = call.argument<String>("text")
                             val inputConnection = currentInputConnection
                             if (inputConnection != null && text != null) {
                                 inputConnection.commitText(text, 1)
                                 result.success(true)
                             } else {
                                 result.error("NO_INPUT", "Input connection or text is null", null)
                             }
                         }
                         // Let the user jump back to their normal keyboard.
                         "switchKeyboard" -> {
                             val imm = getSystemService(INPUT_METHOD_SERVICE) as InputMethodManager
                             imm.showInputMethodPicker()
                             result.success(true)
                         }
                         else -> result.notImplemented()
                     }
                 }
            }

            FlutterEngineCache.getInstance().put(ENGINE_ID, flutterEngine)
        } else {
            flutterEngine = FlutterEngineCache.getInstance().get(ENGINE_ID)
        }
    }

    override fun onCreateInputView(): View {
        // Create Flutter View
        flutterView = FlutterView(this)
        
        // Attach the cached engine
        flutterEngine?.let { engine ->
            flutterView?.attachToFlutterEngine(engine)
        }

        // Size the keyboard in density-independent pixels so it looks the same
        // across screen densities (a raw pixel height does not).
        val heightPx = (KEYBOARD_HEIGHT_DP * resources.displayMetrics.density).toInt()
        flutterView?.layoutParams = FrameLayout.LayoutParams(
             ViewGroup.LayoutParams.MATCH_PARENT,
             heightPx
        )

        return flutterView!!
    }

    override fun onDestroy() {
        super.onDestroy()
        flutterView?.detachFromFlutterEngine()
    }
}
