package app.nobax.app

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.webkit.JavascriptInterface
import android.webkit.PermissionRequest
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import org.json.JSONObject

class MainActivity : Activity() {

    private lateinit var web: WebView
    private var chooser: ValueCallback<Array<Uri>>? = null
    private var cfg = JSONObject()
    private var pendingPayload: String? = null
    private val origin = "https://app.nobax.local/"

    /** Jembatan JS: NobaxAuth.postMessage(json) dan NobaxExit.postMessage('exit') */
    inner class Bridge {
        @JavascriptInterface
        fun postMessage(m: String) {
            runOnUiThread {
                if (m == "exit") {
                    finish()
                } else {
                    try {
                        val j = JSONObject(m)
                        val tok = j.optString("token")
                        val base = j.optString("base")
                        getSharedPreferences("nb", MODE_PRIVATE).edit()
                            .putString("tok", tok).putString("base", base).apply()
                        if (cfg.optBoolean("notify")) {
                            val svc = Intent(this@MainActivity, PollService::class.java)
                            if (tok.isEmpty()) stopService(svc) else startForegroundService(svc)
                        }
                    } catch (_: Exception) {
                    }
                }
            }
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = 0xFF000000.toInt()
        window.navigationBarColor = 0xFF000000.toInt()
        cfg = try {
            JSONObject(assets.open("config.json").bufferedReader().readText())
        } catch (_: Exception) {
            JSONObject()
        }

        val need = mutableListOf(Manifest.permission.CAMERA, Manifest.permission.RECORD_AUDIO)
        if (Build.VERSION.SDK_INT >= 33) need.add(Manifest.permission.POST_NOTIFICATIONS)
        requestPermissions(need.toTypedArray(), 1)

        web = WebView(this)
        setContentView(web)
        web.setBackgroundColor(0xFF000000.toInt())
        val s = web.settings
        s.javaScriptEnabled = true
        s.domStorageEnabled = true
        s.mediaPlaybackRequiresUserGesture = false
        s.allowFileAccess = false
        s.mixedContentMode = WebSettings.MIXED_CONTENT_NEVER_ALLOW
        val bridge = Bridge()
        web.addJavascriptInterface(bridge, "NobaxAuth")
        web.addJavascriptInterface(bridge, "NobaxExit")

        web.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(v: WebView, r: WebResourceRequest): Boolean {
                val u = r.url.toString()
                val own = cfg.optString("url")
                if (u.startsWith(origin) || u.startsWith("about:") || u.startsWith("data:") ||
                    (cfg.optString("mode") == "url" && own.isNotEmpty() && u.startsWith(own))
                ) return false
                try {
                    startActivity(Intent(Intent.ACTION_VIEW, r.url))
                } catch (_: Exception) {
                }
                return true
            }

            override fun onPageFinished(v: WebView, url: String) {
                val p = pendingPayload
                if (p != null) {
                    pendingPayload = null
                    jsOpen(p)
                }
            }
        }

        web.webChromeClient = object : WebChromeClient() {
            override fun onPermissionRequest(request: PermissionRequest) {
                runOnUiThread { request.grant(request.resources) }
            }

            override fun onShowFileChooser(
                w: WebView,
                cb: ValueCallback<Array<Uri>>,
                p: WebChromeClient.FileChooserParams
            ): Boolean {
                chooser?.onReceiveValue(null)
                chooser = cb
                return try {
                    startActivityForResult(p.createIntent(), 77)
                    true
                } catch (_: Exception) {
                    chooser = null
                    false
                }
            }
        }

        pendingPayload = intent?.getStringExtra("payload")
        if (cfg.optString("mode") == "url") {
            web.loadUrl(cfg.optString("url"))
        } else {
            val html = assets.open("index.html").bufferedReader().readText()
            web.loadDataWithBaseURL(origin, html, "text/html", "utf-8", null)
        }
    }

    private fun jsOpen(p: String) {
        web.evaluateJavascript("window.nbxOpen&&nbxOpen(" + JSONObject.quote(p) + ")", null)
    }

    override fun onNewIntent(intent: Intent?) {
        super.onNewIntent(intent)
        intent?.getStringExtra("payload")?.let { jsOpen(it) }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == 77) {
            chooser?.onReceiveValue(
                WebChromeClient.FileChooserParams.parseResult(resultCode, data)
            )
            chooser = null
        } else {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }

    override fun onResume() {
        super.onResume()
        getSharedPreferences("nb", MODE_PRIVATE).edit().putBoolean("fg", true).apply()
    }

    override fun onPause() {
        super.onPause()
        getSharedPreferences("nb", MODE_PRIVATE).edit().putBoolean("fg", false).apply()
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        if (web.canGoBack()) web.goBack() else super.onBackPressed()
    }
}
