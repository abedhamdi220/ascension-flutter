package com.example.game

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val widgetChannelName = "com.example.game/home_widget"
    private val eyeBreakChannelName = "com.example.game/eye_break_notification"
    private val notificationPermissionRequestCode = 4301

    private var widgetChannel: MethodChannel? = null
    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        extractWidgetAction(intent)?.let { action ->
            if (enqueueWidgetAction(action) != null) {
                intent?.removeExtra(AscensionFocusWidgetProvider.EXTRA_WIDGET_ACTION)
            }
        }

        widgetChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            widgetChannelName,
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "updateSnapshot" -> {
                        val attention = call.argument<Int>("attentionPercent") ?: 100
                        val zone = call.argument<String>("attentionZone") ?: "Deep Focus"
                        val rank = call.argument<String>("dailyRank") ?: "Black Iron"
                        val prefs = getSharedPreferences(
                            AscensionFocusWidgetProvider.PREFS_NAME,
                            Context.MODE_PRIVATE,
                        )
                        prefs.edit()
                            .putInt(
                                AscensionFocusWidgetProvider.KEY_ATTENTION_PERCENT,
                                attention.coerceIn(0, 100),
                            )
                            .putString(AscensionFocusWidgetProvider.KEY_ATTENTION_ZONE, zone)
                            .putString(AscensionFocusWidgetProvider.KEY_DAILY_RANK, rank)
                            .apply()
                        AscensionFocusWidgetProvider.updateAll(this)
                        result.success(null)
                    }

                    "peekPendingActions" -> {
                        result.success(peekWidgetActions())
                    }

                    "ackWidgetAction" -> {
                        val id = call.argument<String>("id")
                        val ok = if (!id.isNullOrEmpty()) ackWidgetAction(id) else false
                        result.success(ok)
                    }

                    else -> result.notImplemented()
                }
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            eyeBreakChannelName,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "requestPermission" -> {
                    handleNotificationPermissionRequest(result)
                }

                "markBreakDue" -> {
                    val persisted = EyeBreakNotificationReceiver.isEnabled(this) &&
                        EyeBreakNotificationReceiver.setBreakDue(this, true)
                    result.success(persisted)
                }

                "hasBreakDue" -> {
                    result.success(EyeBreakNotificationReceiver.isBreakDue(this))
                }

                "hasAutomaticBreakDue" -> {
                    result.success(EyeBreakNotificationReceiver.isAutomaticBreakDue(this))
                }

                "hasRecoveryBreakDue" -> {
                    result.success(EyeBreakNotificationReceiver.isRecoveryBreakDue(this))
                }

                "markRecoveryBreakDue" -> {
                    result.success(EyeBreakNotificationReceiver.markRecoveryBreakDue(this))
                }

                "ackAutomaticBreakDue" -> {
                    result.success(EyeBreakNotificationReceiver.clearAutomaticBreakDue(this))
                }

                "ackBreakDue" -> {
                    result.success(EyeBreakNotificationReceiver.clearBreakDue(this))
                }

                "consumeBreakDue" -> {
                    result.success(EyeBreakNotificationReceiver.consumeBreakDue(this))
                }

                "schedule" -> {
                    val delaySeconds = call.argument<Int>("delaySeconds") ?: 0
                    scheduleEyeBreakAlarm(delaySeconds)
                    result.success(null)
                }

                "setEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: true
                    EyeBreakNotificationReceiver.setEnabled(this, enabled)
                    result.success(null)
                }

                "cancelAlarmOnly" -> {
                    cancelEyeBreakAlarm()
                    EyeBreakNotificationReceiver.cancelNotification(this)
                    result.success(null)
                }

                "cancel" -> {
                    cancelEyeBreakAlarm()
                    EyeBreakNotificationReceiver.cancelNotification(this)
                    EyeBreakNotificationReceiver.clearBreakDue(this)
                    result.success(null)
                }

                "showNow" -> {
                    EyeBreakNotificationReceiver.showNotification(this)
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val action = extractWidgetAction(intent) ?: return
        // Persist first with a unique ID so events arriving before Dart registers
        // its MethodCallHandler (or before Navigator accepts) are never lost.
        val id = enqueueWidgetAction(action) ?: return
        intent.removeExtra(AscensionFocusWidgetProvider.EXTRA_WIDGET_ACTION)
        widgetChannel?.invokeMethod(
            "onWidgetAction",
            mapOf("id" to id, "action" to action),
        )
    }

    private fun enqueueWidgetAction(action: String): String? {
        val id = "${System.currentTimeMillis()}_${System.nanoTime()}"
        val entry = "$id:$action"
        val prefs = getSharedPreferences(AscensionFocusWidgetProvider.PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString("pending_action_queue", "") ?: ""
        val next = if (raw.isEmpty()) entry else "$raw,$entry"
        val committed = prefs.edit().putString("pending_action_queue", next).commit()
        if (!committed) {
            Log.e("MainActivity", "Could not persist widget action: $action")
            return null
        }
        return id
    }

    private fun peekWidgetActions(): List<Map<String, String>> {
        val prefs = getSharedPreferences(AscensionFocusWidgetProvider.PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString("pending_action_queue", "") ?: ""
        if (raw.isEmpty()) return emptyList()
        return raw.split(",").mapNotNull { token ->
            val idx = token.indexOf(":")
            if (idx > 0 && idx < token.length - 1) {
                mapOf("id" to token.substring(0, idx), "action" to token.substring(idx + 1))
            } else if (token.isNotEmpty()) {
                mapOf("id" to token, "action" to token)
            } else {
                null
            }
        }
    }

    private fun ackWidgetAction(id: String): Boolean {
        val prefs = getSharedPreferences(AscensionFocusWidgetProvider.PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString("pending_action_queue", "") ?: ""
        if (raw.isEmpty()) return true
        val remaining = raw.split(",").filter { token ->
            token.isNotEmpty() && !token.startsWith("$id:") && token != id
        }
        return prefs.edit().putString("pending_action_queue", remaining.joinToString(",")).commit()
    }

    private fun extractWidgetAction(intent: Intent?): String? {
        val action = intent?.getStringExtra(AscensionFocusWidgetProvider.EXTRA_WIDGET_ACTION)
        return when (action) {
            AscensionFocusWidgetProvider.ACTION_SPEND,
            AscensionFocusWidgetProvider.ACTION_RECOVER -> action
            else -> null
        }
    }

    private fun handleNotificationPermissionRequest(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success(true)
            return
        }
        val status = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.POST_NOTIFICATIONS,
        )
        if (status == PackageManager.PERMISSION_GRANTED) {
            result.success(true)
            return
        }
        pendingPermissionResult?.success(false)
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            notificationPermissionRequestCode,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == notificationPermissionRequestCode) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    private fun scheduleEyeBreakAlarm(delaySeconds: Int) {
        EyeBreakNotificationReceiver.scheduleAlarm(this, delaySeconds)
    }

    private fun cancelEyeBreakAlarm() {
        EyeBreakNotificationReceiver.cancelAlarm(this)
    }
}
