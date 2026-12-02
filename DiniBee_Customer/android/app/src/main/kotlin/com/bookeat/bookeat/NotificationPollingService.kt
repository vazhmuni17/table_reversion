package com.bookeat.bookeat

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import org.json.JSONArray
import org.json.JSONObject
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.TimeUnit

class NotificationPollingService : Service() {

    private var scheduler: ScheduledExecutorService? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        ensureChannels(this)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        ensureChannels(this)
        if (!startForegroundCompat()) {
            stopSelf(startId)
            return START_NOT_STICKY
        }

        val token = readAccessToken(this)
        if (token.isNullOrBlank()) {
            stopForegroundCompat()
            stopSelf(startId)
            return START_NOT_STICKY
        }

        startPollingLoop()
        return START_STICKY
    }

    override fun onTimeout(startId: Int, fgsType: Int) {
        stopForegroundCompat()
        stopSelf(startId)
    }

    override fun onDestroy() {
        scheduler?.shutdownNow()
        scheduler = null
        super.onDestroy()
    }

    private fun startForegroundCompat(): Boolean {
        val ongoingIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val piFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val pendingIntent = PendingIntent.getActivity(this, 0, ongoingIntent, piFlags)

        val notification = NotificationCompat.Builder(this, SYNC_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("DiniBee")
            .setContentText("Listening for order & booking updates")
            .setPriority(NotificationCompat.PRIORITY_MIN)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setVisibility(NotificationCompat.VISIBILITY_SECRET)
            .setOngoing(true)
            .setSilent(true)
            .setShowWhen(false)
            .setContentIntent(pendingIntent)
            .build()

        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    SYNC_NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
                )
            } else {
                startForeground(SYNC_NOTIFICATION_ID, notification)
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun stopForegroundCompat() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
        } catch (_: Exception) {
        }
    }

    private fun startPollingLoop() {
        if (scheduler != null && !scheduler!!.isShutdown) return
        val exec = Executors.newSingleThreadScheduledExecutor()
        scheduler = exec
        exec.scheduleWithFixedDelay(
            { pollSafely() },
            2L,
            POLL_INTERVAL_SECONDS,
            TimeUnit.SECONDS,
        )
    }

    private fun pollSafely() {
        if (isAppInForeground) return

        val token = readAccessToken(this)
        if (token.isNullOrBlank()) {
            stopForegroundCompat()
            stopSelf()
            return
        }

        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val baseUrl = (prefs.getString(KEY_BASE_URL, DEFAULT_BASE_URL) ?: DEFAULT_BASE_URL).trimEnd('/')
        val path = (prefs.getString(KEY_NOTIF_PATH, DEFAULT_NOTIF_PATH) ?: DEFAULT_NOTIF_PATH)
        val normalizedPath = if (path.startsWith("/")) path else "/$path"
        val endpoint = "$baseUrl$normalizedPath?page=0&size=20"

        var connection: HttpURLConnection? = null
        try {
            val url = URL(endpoint)
            connection = (url.openConnection() as HttpURLConnection).apply {
                requestMethod = "GET"
                connectTimeout = 10000
                readTimeout = 10000
                setRequestProperty("Authorization", "Bearer $token")
                setRequestProperty("Accept", "application/json")
            }

            val code = connection.responseCode
            if (code !in 200..299) {
                return
            }

            val body = BufferedReader(InputStreamReader(connection.inputStream)).use { reader ->
                reader.readText()
            }
            handleNotificationsPayload(body)
        } catch (_: Exception) {
            // Keep foreground polling alive across transient offline/network drops.
        } finally {
            try {
                connection?.disconnect()
            } catch (_: Exception) {
            }
        }
    }

    private fun handleNotificationsPayload(rawBody: String) {
        val root = JSONObject(rawBody)
        val dataObj = root.optJSONObject("data")
        val content = dataObj?.optJSONArray("content")
            ?: dataObj?.optJSONArray("items")
            ?: root.optJSONArray("data")
            ?: return

        val newlyDispatchedIds = mutableListOf<String>()
        val seenSnapshot = getSeenIds(this).toMutableSet()

        for (i in 0 until content.length()) {
            val item = content.optJSONObject(i) ?: continue
            val id = item.optString("id", "").trim()
            if (id.isEmpty()) continue

            val isRead = item.optBoolean("read", false) ||
                item.optBoolean("isRead", false) ||
                item.optBoolean("readFlag", false)
            if (isRead) continue
            if (seenSnapshot.contains(id)) continue

            val title = item.optString("title", "DiniBee").trim().ifEmpty { "DiniBee" }
            val message = item.optString("message", "").trim()
                .ifEmpty { item.optString("body", "").trim() }
            val referenceId = item.optString("referenceId", "").trim()

            seenSnapshot.add(id)
            newlyDispatchedIds.add(id)
            showAlertNotification(this, id, title, message, referenceId)
        }

        if (newlyDispatchedIds.isNotEmpty()) {
            markSeenIds(this, newlyDispatchedIds)
        }
    }

    companion object {
        const val PREFS_NAME = "dinibee_bg_notif_prefs"
        const val KEY_BASE_URL = "base_url"
        const val KEY_ACCESS_TOKEN = "access_token"
        const val KEY_NOTIF_PATH = "notifications_path"
        const val KEY_LOGGED_OUT = "logged_out"
        const val KEY_SEEN_IDS = "seen_ids_json"

        const val FLUTTER_PREFS_NAME = "FlutterSharedPreferences"
        const val FLUTTER_JWT_KEY = "flutter.bookeat_customer_jwt"

        const val DEFAULT_BASE_URL = "http://localhost:8080/api/v1"
        const val DEFAULT_NOTIF_PATH = "/customer/notifications"

        const val ALERT_CHANNEL_ID = "dinibee_order_alerts_v2"
        const val SYNC_CHANNEL_ID = "dinibee_customer_sync"
        const val SYNC_NOTIFICATION_ID = 9001
        private const val POLL_INTERVAL_SECONDS = 5L
        private const val MAX_SEEN_IDS = 250

        private val seenLock = Any()

        @Volatile
        var isAppInForeground: Boolean = false

        fun ensureChannels(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

            val soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            val audioAttrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()

            val alertChannel = NotificationChannel(
                ALERT_CHANNEL_ID,
                "DiniBee Order & Booking Alerts",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "High-priority alerts for order status, completions, and bookings"
                enableVibration(true)
                enableLights(true)
                vibrationPattern = longArrayOf(0, 300, 200, 300)
                setSound(soundUri, audioAttrs)
                setShowBadge(true)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            manager.createNotificationChannel(alertChannel)

            val syncChannel = NotificationChannel(
                SYNC_CHANNEL_ID,
                "DiniBee Background Sync",
                NotificationManager.IMPORTANCE_MIN,
            ).apply {
                description = "Keeps live order and table booking notifications active"
                enableVibration(false)
                setSound(null, null)
                setShowBadge(false)
                lockscreenVisibility = Notification.VISIBILITY_SECRET
            }
            manager.createNotificationChannel(syncChannel)
        }

        fun updateConfig(context: Context, baseUrl: String?, accessToken: String?, path: String?) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val editor = prefs.edit()
            if (!baseUrl.isNullOrBlank()) {
                editor.putString(KEY_BASE_URL, baseUrl.trim())
            }
            if (!path.isNullOrBlank()) {
                editor.putString(KEY_NOTIF_PATH, path.trim())
            }
            if (accessToken != null) {
                val trimmed = accessToken.trim()
                if (trimmed.isEmpty()) {
                    editor.putString(KEY_ACCESS_TOKEN, "")
                    editor.putBoolean(KEY_LOGGED_OUT, true)
                } else {
                    editor.putString(KEY_ACCESS_TOKEN, trimmed)
                    editor.putBoolean(KEY_LOGGED_OUT, false)
                }
            }
            editor.apply()
        }

        fun clearAuthAndStop(context: Context) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putString(KEY_ACCESS_TOKEN, "")
                .putBoolean(KEY_LOGGED_OUT, true)
                .apply()
            try {
                context.stopService(Intent(context, NotificationPollingService::class.java))
            } catch (_: Exception) {
            }
        }

        fun readAccessToken(context: Context): String? {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            if (prefs.getBoolean(KEY_LOGGED_OUT, false)) {
                return null
            }
            val direct = prefs.getString(KEY_ACCESS_TOKEN, null)?.trim()
            if (!direct.isNullOrEmpty()) return direct

            val flutterPrefs = context.getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)
            val fallback = flutterPrefs.getString(FLUTTER_JWT_KEY, null)?.trim()
            return if (fallback.isNullOrEmpty()) null else fallback
        }

        fun startIfConfigured(context: Context) {
            val token = readAccessToken(context)
            if (token.isNullOrBlank()) return
            ensureChannels(context)
            val intent = Intent(context, NotificationPollingService::class.java)
            try {
                ContextCompat.startForegroundService(context, intent)
            } catch (_: Exception) {
            }
        }

        fun getSeenIds(context: Context): List<String> {
            synchronized(seenLock) {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val raw = prefs.getString(KEY_SEEN_IDS, null) ?: return emptyList()
                return try {
                    val arr = JSONArray(raw)
                    val list = ArrayList<String>(arr.length())
                    for (i in 0 until arr.length()) {
                        val value = arr.optString(i, "").trim()
                        if (value.isNotEmpty()) list.add(value)
                    }
                    list
                } catch (_: Exception) {
                    emptyList()
                }
            }
        }

        fun markSeenIds(context: Context, ids: List<String>) {
            if (ids.isEmpty()) return
            synchronized(seenLock) {
                val merged = LinkedHashSet<String>(getSeenIds(context))
                for (id in ids) {
                    val clean = id.trim()
                    if (clean.isNotEmpty()) merged.add(clean)
                }
                val list = merged.toMutableList()
                if (list.size > MAX_SEEN_IDS) {
                    val trimmed = list.subList(list.size - MAX_SEEN_IDS, list.size)
                    list.clear()
                    list.addAll(trimmed)
                }
                val arr = JSONArray()
                for (item in list) {
                    arr.put(item)
                }
                context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    .edit()
                    .putString(KEY_SEEN_IDS, arr.toString())
                    .apply()
            }
        }

        fun hasNotificationPermission(context: Context): Boolean {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                if (ContextCompat.checkSelfPermission(
                        context,
                        Manifest.permission.POST_NOTIFICATIONS,
                    ) != PackageManager.PERMISSION_GRANTED
                ) {
                    return false
                }
            }
            return NotificationManagerCompat.from(context).areNotificationsEnabled()
        }

        fun showAlertNotification(
            context: Context,
            dedupKey: String,
            title: String,
            message: String,
            payload: String,
            explicitId: Int? = null,
        ) {
            if (!hasNotificationPermission(context)) return
            ensureChannels(context)

            val rawId = explicitId ?: (dedupKey.hashCode() and 0x7fffffff)
            val safeId = if (rawId == 0 || rawId == SYNC_NOTIFICATION_ID) rawId + 10000 else rawId

            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra("payload", payload)
            }
            val piFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            val pendingIntent = PendingIntent.getActivity(context, safeId, intent, piFlags)

            val builder = NotificationCompat.Builder(context, ALERT_CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(message)
                .setStyle(NotificationCompat.BigTextStyle().bigText(message))
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setDefaults(NotificationCompat.DEFAULT_ALL)
                .setCategory(NotificationCompat.CATEGORY_MESSAGE)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setAutoCancel(true)
                .setVibrate(longArrayOf(0, 300, 200, 300))
                .setContentIntent(pendingIntent)

            try {
                NotificationManagerCompat.from(context).notify(safeId, builder.build())
            } catch (_: SecurityException) {
            }
        }
    }
}
