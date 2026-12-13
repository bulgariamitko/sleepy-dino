package com.kiddrawing.kid_drawing

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kid_drawing/lock")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        // Parent lock: Android "screen pinning" keeps the child inside the app.
                        "lock" -> { startLockTask(); result.success(true) }
                        "unlock" -> { stopLockTask(); result.success(true) }
                        // Download a new APK and open Android's installer.
                        "installUpdate" -> installUpdate(call.argument<String>("url")!!, result)
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("channel", e.message, null)
                }
            }
    }

    private fun installUpdate(url: String, result: MethodChannel.Result) {
        val main = Handler(Looper.getMainLooper())
        Thread {
            try {
                val dir = File(cacheDir, "updates").apply { mkdirs() }
                val apk = File(dir, "update.apk")
                var conn = URL(url).openConnection() as HttpURLConnection
                var hops = 0
                // GitHub sends the download through a couple of redirects.
                while (conn.responseCode in 301..308 && hops++ < 5) {
                    val next = conn.getHeaderField("Location")
                    conn.disconnect()
                    conn = URL(next).openConnection() as HttpURLConnection
                }
                if (conn.responseCode != 200) throw Exception("HTTP ${conn.responseCode}")
                conn.inputStream.use { input -> apk.outputStream().use { input.copyTo(it) } }
                conn.disconnect()
                main.post {
                    try {
                        if (Build.VERSION.SDK_INT >= 26 && !packageManager.canRequestPackageInstalls()) {
                            startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:$packageName")))
                        }
                        val uri = FileProvider.getUriForFile(this, "$packageName.updates", apk)
                        startActivity(Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(uri, "application/vnd.android.package-archive")
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                        })
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("install", e.message, null)
                    }
                }
            } catch (e: Exception) {
                main.post { result.error("download", e.message, null) }
            }
        }.start()
    }
}
