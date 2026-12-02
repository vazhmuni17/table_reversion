package tech.dinibee.partner

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "tech.dinibee/notifications"
    private val NOTIFICATION_PERMISSION_REQUEST_CODE = 101

    override fun onResume() {
        super.onResume()
        NotificationPollingService.isAppInForeground = true
        NotificationPollingService.startIfConfigured(this)
    }

    override fun onPause() {
        NotificationPollingService.isAppInForeground = false
        super.onPause()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == NOTIFICATION_PERMISSION_REQUEST_CODE &&
            grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        ) {
            NotificationPollingService.startIfConfigured(this)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        NotificationPollingService.ensureChannels(this)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "showNotification" -> {
                    val title = call.argument<String>("title") ?: "DiniBee Partner"
                    val message = call.argument<String>("message") ?: ""
                    val id = call.argument<Int>("id")
                    val dedupKey = call.argument<String>("dedupKey")
                        ?: (id?.toString() ?: System.currentTimeMillis().toString())
                    val payload = call.argument<String>("payload") ?: ""
                    NotificationPollingService.showAlertNotification(
                        this,
                        dedupKey,
                        title,
                        message,
                        payload,
                        id,
                    )
                    result.success(true)
                }
                "requestPermission" -> {
                    val granted = NotificationPollingService.hasNotificationPermission(this)
                    if (!granted && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        val hasRuntimeGrant = ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.POST_NOTIFICATIONS,
                        ) == PackageManager.PERMISSION_GRANTED
                        if (!hasRuntimeGrant) {
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                NOTIFICATION_PERMISSION_REQUEST_CODE,
                            )
                        }
                    }
                    result.success(granted)
                }
                "syncNotificationConfig" -> {
                    val baseUrl = call.argument<String>("baseUrl")
                    val accessToken = call.argument<String>("accessToken")
                    val path = call.argument<String>("notificationsPath")
                    NotificationPollingService.updateConfig(this, baseUrl, accessToken, path)
                    if (accessToken != null && accessToken.trim().isEmpty()) {
                        NotificationPollingService.clearAuthAndStop(this)
                    } else {
                        NotificationPollingService.startIfConfigured(this)
                    }
                    result.success(true)
                }
                "markNotificationsSeen" -> {
                    val ids = call.argument<List<String>>("ids") ?: emptyList()
                    NotificationPollingService.markSeenIds(this, ids)
                    result.success(true)
                }
                "getSeenNotificationIds" -> {
                    result.success(NotificationPollingService.getSeenIds(this))
                }
                "stopNotificationSync" -> {
                    NotificationPollingService.clearAuthAndStop(this)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
