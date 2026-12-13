package com.example.project

import android.annotation.SuppressLint
import android.app.Activity
import android.app.AlertDialog
import android.graphics.Color
import android.net.Uri
import android.os.Bundle
import android.view.ViewGroup
import android.webkit.WebChromeClient
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat

class GameActivity : Activity() {
    private lateinit var game: WebView

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val launchUrl = requireNotNull(intent.getStringExtra("url"))
        val home = Uri.parse(requireNotNull(intent.getStringExtra("home")))
        val shortcut = requireNotNull(intent.getStringExtra("shortcut"))

        WindowCompat.setDecorFitsSystemWindows(window, false)
        game = WebView(this).apply {
            setBackgroundColor(Color.BLACK)
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.allowFileAccess = false
            settings.allowContentAccess = false
            webChromeClient = WebChromeClient()
            webViewClient = object : WebViewClient() {
                override fun shouldOverrideUrlLoading(
                    view: WebView, request: WebResourceRequest
                ): Boolean {
                    if (!request.isForMainFrame) return false
                    val target = request.url
                    if (target.scheme != home.scheme || target.authority != home.authority) {
                        return true
                    }
                    if (target.portalPath() == home.portalPath()) {
                        finish()
                        return true
                    }
                    return false
                }

                override fun onPageFinished(view: WebView, url: String) {
                    if (!isFinishing && !isDestroyed) {
                        view.evaluateJavascript(shortcut, null)
                    }
                }

                override fun onReceivedError(
                    view: WebView, request: WebResourceRequest, error: WebResourceError
                ) {
                    if (!request.isForMainFrame || isFinishing || isDestroyed) return
                    AlertDialog.Builder(this@GameActivity)
                        .setMessage("游戏加载失败")
                        .setPositiveButton("重试") { _, _ -> view.loadUrl(launchUrl) }
                        .setNegativeButton("返回游戏库") { _, _ -> finish() }
                        .setOnCancelListener { finish() }
                        .show()
                }
            }
        }
        setContentView(game)
        game.requestFocus()
        game.loadUrl(launchUrl)
    }

    private fun Uri.portalPath() = encodedPath.orEmpty().removeSuffix("/index.html").trimEnd('/')

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (!hasFocus) return
        val controller = WindowCompat.getInsetsController(window, window.decorView)
        controller.systemBarsBehavior =
            WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
        controller.hide(WindowInsetsCompat.Type.systemBars())
    }

    override fun onResume() {
        super.onResume()
        game.onResume()
    }

    override fun onPause() {
        game.onPause()
        super.onPause()
    }

    override fun onDestroy() {
        game.stopLoading()
        (game.parent as? ViewGroup)?.removeView(game)
        game.destroy()
        super.onDestroy()
    }
}
