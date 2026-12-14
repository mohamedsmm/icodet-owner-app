package net.icodet.owner

import android.app.role.RoleManager
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// local_auth needs a FragmentActivity to show the biometric prompt.
class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Keeps the home-screen widget current while the app is closed.
        WidgetRefresh.schedule(applicationContext)
        // The bridge's call-state listener, when the phone allows it.
        CallTracker.start(applicationContext)
    }

    /// Kept so the activity can tell Dart when the role answer arrives.
    private var channel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val methodChannel =
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        channel = methodChannel
        methodChannel
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // ACTION_DIAL opens the dialer with the number filled in.
                    // It needs no permission: the owner taps the call button.
                    "dial" -> {
                        val number = call.argument<String>("number")
                        if (number.isNullOrBlank()) {
                            result.error("no_number", "A phone number is required.", null)
                            return@setMethodCallHandler
                        }
                        try {
                            startActivity(
                                Intent(Intent.ACTION_DIAL, Uri.parse("tel:" + Uri.encode(number)))
                            )
                            result.success(true)
                        } catch (error: Exception) {
                            result.error("dial_failed", error.message, null)
                        }
                    }
                    // The system stops showing the permission dialog after two
                    // refusals, so the app sends the owner to the settings page.
                    "openNotificationSettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(true)
                        } catch (error: Exception) {
                            result.error("settings_failed", error.message, null)
                        }
                    }
                    // ROLE_CALL_SCREENING is granted by the user in a system
                    // dialog. Only one app on the device can hold it, so the app
                    // asks, then re-reads the state instead of assuming.
                    "callScreeningStatus" -> result.success(callScreeningStatus())
                    "requestCallScreening" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val roleManager = getSystemService(RoleManager::class.java)
                        if (roleManager == null || !roleManager.isRoleAvailable(RoleManager.ROLE_CALL_SCREENING)) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        if (roleManager.isRoleHeld(RoleManager.ROLE_CALL_SCREENING)) {
                            result.success(true)
                            return@setMethodCallHandler
                        }
                        val intent = roleManager.createRequestRoleIntent(RoleManager.ROLE_CALL_SCREENING)
                        startActivityForResult(intent, CALL_SCREENING_REQUEST)
                        result.success(false)
                    }
                    "hasPhoneState" -> result.success(
                        checkSelfPermission(android.Manifest.permission.READ_PHONE_STATE) ==
                            android.content.pm.PackageManager.PERMISSION_GRANTED
                    )
                    "requestPhoneState" -> {
                        requestPermissions(
                            arrayOf(android.Manifest.permission.READ_PHONE_STATE),
                            PHONE_STATE_REQUEST
                        )
                        result.success(true)
                    }
                    "dropCallQueue" -> {
                        val count = call.argument<Int>("count") ?: 0
                        CallQueue.drop(applicationContext, count)
                        result.success(true)
                    }
                    "callQueue" -> result.success(CallQueue.read(applicationContext))
                    "callQueueCount" -> result.success(CallQueue.count(applicationContext))
                    "clearCallQueue" -> {
                        CallQueue.clear(applicationContext)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /// The role dialog is answered outside the app, so the result is read here
    /// and pushed to Dart. Without this the screen kept showing the state from
    /// before the owner answered.
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != CALL_SCREENING_REQUEST) return
        channel?.invokeMethod("callScreeningChanged", callScreeningStatus())
    }

    private fun callScreeningStatus(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return false
        val roleManager = getSystemService(RoleManager::class.java) ?: return false
        return roleManager.isRoleHeld(RoleManager.ROLE_CALL_SCREENING)
    }

    private companion object {
        const val CHANNEL = "net.icodet.owner/native"
        const val CALL_SCREENING_REQUEST = 41
        const val PHONE_STATE_REQUEST = 42
    }
}
