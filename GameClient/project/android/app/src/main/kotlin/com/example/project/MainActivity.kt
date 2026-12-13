package com.example.project

import android.content.Intent
import android.os.Bundle
import android.view.View
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.webviewflutter.WebViewFlutterAndroidExternalApi

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Listen above FlutterView so it still receives the original keyboard insets.
        val content = findViewById<View>(android.R.id.content)
        var keyboardVisible = false
        val restoreFullscreen = Runnable { if (hasWindowFocus()) hideSystemBars() }
        ViewCompat.setOnApplyWindowInsetsListener(content) { view, insets ->
            val visible = insets.isVisible(WindowInsetsCompat.Type.ime())
            if (visible != keyboardVisible) {
                keyboardVisible = visible
                view.removeCallbacks(restoreFullscreen)
                // Android blocks hiding the bars for one second after IME dismissal.
                if (!visible) view.postDelayed(restoreFullscreen, 1100)
            }
            insets
        }
    }

    override fun onPostResume() {
        super.onPostResume()
        // Flutter reapplies its default system UI in onPostResume.
        hideSystemBars()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) hideSystemBars()
    }

    private fun hideSystemBars() {
        val controller = WindowCompat.getInsetsController(window, window.decorView)
        controller.systemBarsBehavior =
            WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
        controller.hide(WindowInsetsCompat.Type.systemBars())
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(WebViewFocusPlugin())
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sakura_game/native_game")
            .setMethodCallHandler { call, result ->
                if (call.method != "open") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val intent = Intent(this, GameActivity::class.java).apply {
                    putExtra("url", call.argument<String>("url"))
                    putExtra("home", call.argument<String>("home"))
                    putExtra("shortcut", call.argument<String>("shortcut"))
                }
                try {
                    startActivity(intent)
                    result.success(null)
                } catch (error: RuntimeException) {
                    result.error("open_failed", error.message, null)
                }
            }
    }
}

private class WebViewFocusPlugin : FlutterPlugin {
    private var channel: MethodChannel? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, "sakura_game/webview_focus").apply {
            setMethodCallHandler { call, result ->
                if (call.method != "requestFocus") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val identifier = call.arguments as? Number
                val view = identifier?.let {
                    WebViewFlutterAndroidExternalApi.getWebView(binding, it.toLong())
                }
                if (view?.isAttachedToWindow == true) {
                    view.isFocusableInTouchMode = true
                    result.success(view.requestFocus())
                } else {
                    result.success(false)
                }
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }
}
