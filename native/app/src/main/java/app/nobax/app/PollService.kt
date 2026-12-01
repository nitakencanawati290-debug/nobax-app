package app.nobax.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

/** Layanan latar belakang: membaca /api/poll lalu menampilkan notifikasi. */
class PollService : Service() {

    @Volatile
    private var running = false
    private var last = -1L
    private var key = ""

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val nm = getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(
            NotificationChannel("svc", "Layanan Nobax", NotificationManager.IMPORTANCE_LOW)
        )
        nm.createNotificationChannel(
            NotificationChannel("msg", "Pesan", NotificationManager.IMPORTANCE_HIGH)
        )
        val call = NotificationChannel("call", "Panggilan", NotificationManager.IMPORTANCE_HIGH)
        call.enableVibration(true)
        nm.createNotificationChannel(call)

        val n = Notification.Builder(this, "svc")
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(getString(R.string.app_name))
            .setContentText("Terhubung untuk notifikasi")
            .build()
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(888, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
        } else {
            startForeground(888, n)
        }
        if (!running) {
            running = true
            Thread { loop() }.start()
        }
        return START_STICKY
    }

    override fun onDestroy() {
        running = false
        super.onDestroy()
    }

    private fun loop() {
        while (running) {
            try {
                val p = getSharedPreferences("nb", Context.MODE_PRIVATE)
                val tok = p.getString("tok", "") ?: ""
                val base = p.getString("base", "") ?: ""
                if (tok.isEmpty() || base.isEmpty()) {
                    Thread.sleep(3000)
                    continue
                }
                if (key != tok + base) {
                    key = tok + base
                    last = -1
                }
                val after = if (last < 0) 999999999L else last
                val c = URL("$base/api/poll?after=$after").openConnection() as HttpURLConnection
                c.connectTimeout = 8000
                c.readTimeout = 10000
                c.setRequestProperty("x-token", tok)
                c.setRequestProperty("x-native", "1")
                val body = c.inputStream.bufferedReader().readText()
                c.disconnect()
                val j = JSONObject(body)
                if (j.optBoolean("reset")) {
                    last = j.getLong("seq")
                } else {
                    val list = j.getJSONArray("list")
                    val fg = p.getBoolean("fg", false)
                    for (k in 0 until list.length()) {
                        val e = list.getJSONObject(k)
                        val s = e.getLong("s")
                        if (s > last) last = s
                        if (e.getString("ev") == "note") show(e.getJSONObject("d"), fg)
                    }
                }
            } catch (_: Exception) {
            }
            try {
                Thread.sleep(3000)
            } catch (_: Exception) {
            }
        }
    }

    private fun show(d: JSONObject, fg: Boolean) {
        val nm = getSystemService(NotificationManager::class.java)
        val t = d.optString("t")
        val age = d.optLong("_age", 0)
        if (t == "callend") {
            nm.cancel(777)
            return
        }
        if (fg) return
        val id = if (t == "call") 777 else (d.optString("tag", "x").hashCode() and 0x7fffffff)
        val payload = JSONObject().put("chat", d.optString("chat")).toString()
        val open = Intent(this, MainActivity::class.java)
            .putExtra("payload", payload)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_NEW_TASK)
        val pi = PendingIntent.getActivity(
            this, id, open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        if (t == "call") {
            if (age > 45000) return
            val b = Notification.Builder(this, "call")
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(d.optString("title"))
                .setContentText(d.optString("body"))
                .setCategory(Notification.CATEGORY_CALL)
                .setFullScreenIntent(pi, true)
                .setContentIntent(pi)
                .setTimeoutAfter(45000)
                .setAutoCancel(true)
            nm.notify(777, b.build())
            return
        }
        if (age > 600000) return
        val body = d.optString("body")
        val b = Notification.Builder(this, "msg")
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(d.optString("title"))
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setContentIntent(pi)
            .setAutoCancel(true)
        nm.notify(id, b.build())
    }
}
