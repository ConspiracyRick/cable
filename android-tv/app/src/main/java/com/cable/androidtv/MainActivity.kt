package com.cable.androidtv

import android.annotation.SuppressLint
import android.os.Bundle
import android.view.KeyEvent
import android.webkit.WebChromeClient
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.appcompat.app.AppCompatActivity
import java.io.BufferedReader

class MainActivity : AppCompatActivity() {
    private lateinit var webView: WebView
    private var lastBackPress = 0L

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        webView = findViewById(R.id.webview)
        webView.settings.apply {
            javaScriptEnabled = true
            domStorageEnabled = true
            databaseEnabled = true
            mediaPlaybackRequiresUserGesture = false
            allowFileAccess = true
            allowContentAccess = true
            allowFileAccessFromFileURLs = true
            allowUniversalAccessFromFileURLs = true
            cacheMode = WebSettings.LOAD_DEFAULT
            useWideViewPort = true
            loadWithOverviewMode = true
            builtInZoomControls = false
            displayZoomControls = false
            mixedContentMode = WebSettings.MIXED_CONTENT_ALWAYS_ALLOW
        }
        webView.webViewClient = WebViewClient()
        webView.webChromeClient = WebChromeClient()
        webView.webViewClient = object : WebViewClient() {
            override fun onPageFinished(view: WebView, url: String) {
                super.onPageFinished(view, url)
                injectCableBridge(view)
            }
        }
        webView.settings.userAgentString =
            webView.settings.userAgentString + " CableApp/1.1 AndroidTV"

        webView.setInitialScale(100)
        webView.loadUrl("file:///android_asset/cable/index.html?tv=1")
        webView.requestFocus()
    }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (event.action != KeyEvent.ACTION_DOWN) return super.dispatchKeyEvent(event)

        val keyName = when (event.keyCode) {
            KeyEvent.KEYCODE_DPAD_UP -> "ArrowUp"
            KeyEvent.KEYCODE_DPAD_DOWN -> "ArrowDown"
            KeyEvent.KEYCODE_DPAD_LEFT -> "ArrowLeft"
            KeyEvent.KEYCODE_DPAD_RIGHT -> "ArrowRight"
            KeyEvent.KEYCODE_DPAD_CENTER,
            KeyEvent.KEYCODE_ENTER -> "Enter"
            KeyEvent.KEYCODE_CHANNEL_UP,
            KeyEvent.KEYCODE_DPAD_UP_RIGHT -> "ChannelUp"
            KeyEvent.KEYCODE_CHANNEL_DOWN,
            KeyEvent.KEYCODE_DPAD_DOWN_LEFT -> "ChannelDown"
            KeyEvent.KEYCODE_MEDIA_PLAY,
            KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE -> "MediaPlayPause"
            KeyEvent.KEYCODE_MEDIA_FAST_FORWARD -> "MediaFastForward"
            KeyEvent.KEYCODE_MEDIA_REWIND -> "MediaRewind"
            KeyEvent.KEYCODE_MENU -> "ContextMenu"
            KeyEvent.KEYCODE_GUIDE -> "Guide"
            KeyEvent.KEYCODE_INFO -> "View"
            KeyEvent.KEYCODE_BOOKMARK -> "Favorite"
            KeyEvent.KEYCODE_CAPTIONS -> "Captions"
            KeyEvent.KEYCODE_LAST_CHANNEL,
            KeyEvent.KEYCODE_MUTE -> "Last"
            KeyEvent.KEYCODE_0 -> "0"
            KeyEvent.KEYCODE_1 -> "1"
            KeyEvent.KEYCODE_2 -> "2"
            KeyEvent.KEYCODE_3 -> "3"
            KeyEvent.KEYCODE_4 -> "4"
            KeyEvent.KEYCODE_5 -> "5"
            KeyEvent.KEYCODE_6 -> "6"
            KeyEvent.KEYCODE_7 -> "7"
            KeyEvent.KEYCODE_8 -> "8"
            KeyEvent.KEYCODE_9 -> "9"
            KeyEvent.KEYCODE_BACK -> "Escape"
            else -> null
        }

        if (keyName == "Escape") {
            val now = System.currentTimeMillis()
            if (now - lastBackPress < 2500) {
                finish()
            } else {
                lastBackPress = now
                webView.evaluateJavascript("window.__cableBack ? window.__cableBack() : (window.history.length > 1 ? (history.back(), 'handled') : 'exit')", null)
            }
            return true
        }

        if (keyName != null) {
            val repeat = if (event.repeatCount > 0) "true" else "false"
            webView.evaluateJavascript(
                "window.__cableKey ? window.__cableKey(${keyName.toJson()}, $repeat) : document.dispatchEvent(new KeyboardEvent('keydown',{key:${keyName.toJson()},bubbles:true,cancelable:true}))",
                null
            )
            return true
        }

        return super.dispatchKeyEvent(event)
    }

    private fun String.toJson(): String =
        "\"" + replace("\\", "\\\\").replace("\"", "\\\"") + "\""

    private fun injectCableBridge(view: WebView) {
        try {
            val bridge = assets.open("cable/cablebridge.js")
                .bufferedReader()
                .use(BufferedReader::readText)
            view.evaluateJavascript(bridge, null)
        } catch (_: Exception) {
            // The app can still use the direct DOM keyboard fallback.
        }
    }

    override fun onBackPressed() {
        finish()
    }
}
