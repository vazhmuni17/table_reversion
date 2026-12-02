package com.bookeat.bookeat

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.google.android.gms.auth.api.signin.GoogleSignIn
import com.google.android.gms.auth.api.signin.GoogleSignInOptions
import com.google.android.gms.common.api.ApiException
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    private val CHANNEL = "tech.dinibee/notifications"
    private val AUTH_CHANNEL = "tech.dinibee/auth"
    private val NOTIFICATION_PERMISSION_REQUEST_CODE = 101
    private val LEGACY_GOOGLE_SIGN_IN_REQUEST_CODE = 9104

    private var pendingLegacyGoogleResult: MethodChannel.Result? = null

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
                    val title = call.argument<String>("title") ?: "DiniBee"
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

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUTH_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getSigningInfo" -> {
                    result.success(
                        mapOf(
                            "packageName" to packageName,
                            "sha1" to getAppSigningSha1(),
                        ),
                    )
                }
                "signInLegacy" -> {
                    val serverClientId = call.argument<String>("serverClientId")?.trim()
                    launchLegacyGoogleSignIn(serverClientId, result)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == LEGACY_GOOGLE_SIGN_IN_REQUEST_CODE) {
            handleLegacyGoogleSignInResult(data)
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun launchLegacyGoogleSignIn(serverClientId: String?, result: MethodChannel.Result) {
        if (pendingLegacyGoogleResult != null) {
            result.error("IN_PROGRESS", "A Google Sign-In request is already in progress.", null)
            return
        }
        pendingLegacyGoogleResult = result

        val optionsBuilder = GoogleSignInOptions.Builder(GoogleSignInOptions.DEFAULT_SIGN_IN)
            .requestEmail()
            .requestProfile()
        if (!serverClientId.isNullOrEmpty()) {
            optionsBuilder.requestIdToken(serverClientId)
        }

        val client = GoogleSignIn.getClient(this, optionsBuilder.build())
        client.signOut().addOnCompleteListener(this) {
            try {
                @Suppress("DEPRECATION")
                startActivityForResult(client.signInIntent, LEGACY_GOOGLE_SIGN_IN_REQUEST_CODE)
            } catch (e: Exception) {
                val pending = pendingLegacyGoogleResult
                pendingLegacyGoogleResult = null
                pending?.error("LAUNCH_FAILED", e.message ?: "Unable to open Google Sign-In", null)
            }
        }
    }

    private fun handleLegacyGoogleSignInResult(data: Intent?) {
        val pending = pendingLegacyGoogleResult ?: return
        pendingLegacyGoogleResult = null

        val task = GoogleSignIn.getSignedInAccountFromIntent(data)
        try {
            val account = task.getResult(ApiException::class.java)
            pending.success(
                mapOf(
                    "idToken" to (account.idToken ?: ""),
                    "email" to (account.email ?: ""),
                    "firstName" to (account.givenName ?: ""),
                    "lastName" to (account.familyName ?: ""),
                    "displayName" to (account.displayName ?: ""),
                ),
            )
        } catch (e: ApiException) {
            pending.error(
                "LEGACY_GOOGLE_${e.statusCode}",
                e.message ?: "Google Sign-In failed (code ${e.statusCode})",
                mapOf("statusCode" to e.statusCode),
            )
        } catch (e: Exception) {
            pending.error(
                "LEGACY_GOOGLE_UNKNOWN",
                e.message ?: "Google Sign-In failed",
                null,
            )
        }
    }

    @Suppress("DEPRECATION")
    private fun getAppSigningSha1(): String {
        return try {
            val certs = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val info = packageManager.getPackageInfo(
                    packageName,
                    PackageManager.GET_SIGNING_CERTIFICATES,
                )
                val signingInfo = info.signingInfo
                if (signingInfo == null) {
                    emptyArray()
                } else {
                    val active = signingInfo.apkContentsSigners
                    if (active != null && active.isNotEmpty()) {
                        active
                    } else {
                        signingInfo.signingCertificateHistory ?: emptyArray()
                    }
                }
            } else {
                packageManager.getPackageInfo(packageName, PackageManager.GET_SIGNATURES).signatures
                    ?: emptyArray()
            }
            val cert = certs.firstOrNull() ?: return ""
            val digest = MessageDigest.getInstance("SHA-1").digest(cert.toByteArray())
            digest.joinToString(":") { "%02X".format(it) }
        } catch (_: Exception) {
            ""
        }
    }
}
