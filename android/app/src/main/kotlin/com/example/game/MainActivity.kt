package com.example.game

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val widgetChannelName = "com.example.game/home_widget"
    private val eyeBreakChannelName = "com.example.game/eye_break_notification"
    private val sessionNotificationChannelName = "com.example.game/session_notification"
    private val notificationPermissionRequestCode = 4301

    private var widgetChannel: MethodChannel? = null
    private var eyeBreakChannel: MethodChannel? = null
    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        extractWidgetAction(intent)?.let { action ->
            if (enqueueWidgetAction(action) != null) {
                intent?.removeExtra(AscensionFocusWidgetProvider.EXTRA_WIDGET_ACTION)
            }
        }
        intent?.getStringExtra(EyeBreakNotificationReceiver.EXTRA_NOTIFICATION_PAYLOAD)
            ?.takeIf { it.isNotBlank() }
            ?.let { payload ->
                if (enqueueNotificationTap(payload) != null) {
                    intent?.removeExtra(EyeBreakNotificationReceiver.EXTRA_NOTIFICATION_PAYLOAD)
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

        eyeBreakChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            eyeBreakChannelName,
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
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

                    "getRecoverySessionId" -> {
                        result.success(EyeBreakNotificationReceiver.getRecoverySessionId(this))
                    }

                    "markRecoveryBreakDue" -> {
                        val sessionId = call.argument<String>("sessionId")
                        val kind = call.argument<String>("kind")
                        result.success(
                            EyeBreakNotificationReceiver.markRecoveryBreakDue(
                                this,
                                sessionId = sessionId,
                                kind = kind,
                            ),
                        )
                    }

                    "clearRecoveryBreakDue" -> {
                        val sessionId = call.argument<String>("sessionId")
                        result.success(
                            EyeBreakNotificationReceiver.clearRecoveryBreakDue(
                                this,
                                expectedSessionId = sessionId,
                            ),
                        )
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
                        result.success(null)
                    }

                    "cancelNotification" -> {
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
                        val isRecovery = call.argument<Boolean>("isRecovery")
                            ?: EyeBreakNotificationReceiver.isRecoveryBreakDue(this)
                        EyeBreakNotificationReceiver.showNotification(this, isRecovery = isRecovery)
                        result.success(null)
                    }

                    "peekPendingNotificationTaps" -> {
                        result.success(peekPendingNotificationTaps())
                    }

                    "ackNotificationTap" -> {
                        val id = call.argument<String>("id")
                        result.success(!id.isNullOrBlank() && ackNotificationTap(id))
                    }

                    else -> result.notImplemented()
                }
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            sessionNotificationChannelName,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "areNotificationsEnabled" -> {
                    result.success(SessionNotificationReceiver.areNotificationsEnabled(this))
                }

                "openNotificationSettings" -> {
                    val settingsIntent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                            putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                        }
                    } else {
                        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                            data = android.net.Uri.fromParts("package", packageName, null)
                        }
                    }
                    settingsIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    try {
                        startActivity(settingsIntent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }

                "scheduleSession" -> {
                    val kind = call.argument<String>("kind")
                    val sessionId = call.argument<String>("sessionId")
                    val delaySeconds = call.argument<Int>("delaySeconds") ?: 0
                    val title = call.argument<String>("title")
                    val body = call.argument<String>("body")
                    if (!kind.isNullOrBlank() && !sessionId.isNullOrBlank()) {
                        SessionNotificationReceiver.schedule(
                            this,
                            kind = kind,
                            sessionId = sessionId,
                            delaySeconds = delaySeconds,
                            title = title,
                            body = body,
                        )
                    }
                    result.success(null)
                }

                "cancelSession" -> {
                    val kind = call.argument<String>("kind")
                    val sessionId = call.argument<String>("sessionId")
                    if (!kind.isNullOrBlank() && !sessionId.isNullOrBlank()) {
                        SessionNotificationReceiver.cancel(this, kind, sessionId)
                    }
                    result.success(null)
                }

                "cancelAllSessions" -> {
                    SessionNotificationReceiver.cancelAll(this)
                    result.success(null)
                }

                "reconcileSessions" -> {
                    SessionNotificationReceiver.reconcileActiveSessions(
                        context = this,
                        spendSessionId = call.argument<String>("spendSessionId"),
                        spendTargetSessionId = call.argument<String>("spendTargetSessionId"),
                        spendTargetDelaySeconds = call.argument<Number>("spendTargetDelaySeconds")?.toInt(),
                        spendItemName = call.argument<String>("spendItemName"),
                        spendCapDelaySeconds = call.argument<Number>("spendCapDelaySeconds")?.toInt(),
                        spendLiveWhenWallMs = call.argument<Number>("spendLiveWhenWallMs")?.toLong(),
                        spendLiveCountDown = call.argument<Boolean>("spendLiveCountDown") ?: false,
                        spendPausedSessionId = call.argument<String>("spendPausedSessionId"),
                        spendResumeAsContinue = call.argument<Boolean>("spendResumeAsContinue") ?: false,
                        chessSessionId = call.argument<String>("chessSessionId"),
                        chessPausedSessionId = call.argument<String>("chessPausedSessionId"),
                        chessCheckInDelaySeconds = call.argument<Number>("chessCheckInDelaySeconds")?.toInt(),
                        chessCapDelaySeconds = call.argument<Number>("chessCapDelaySeconds")?.toInt(),
                        chessLiveWhenWallMs = call.argument<Number>("chessLiveWhenWallMs")?.toLong(),
                        skillSessionId = call.argument<String>("skillSessionId"),
                        skillPausedSessionId = call.argument<String>("skillPausedSessionId"),
                        skillCapDelaySeconds = call.argument<Number>("skillCapDelaySeconds")?.toInt(),
                        skillName = call.argument<String>("skillName"),
                        skillLiveWhenWallMs = call.argument<Number>("skillLiveWhenWallMs")?.toLong(),
                    )
                    result.success(null)
                }

                "showPausedSession" -> {
                    val kind = call.argument<String>("kind")
                    val sessionId = call.argument<String>("sessionId")
                    val title = call.argument<String>("title") ?: "Session paused"
                    val body = call.argument<String>("body") ?: "Resume when you are ready."
                    val resumeLabel = call.argument<String>("resumeLabel") ?: "Resume"
                    if (!kind.isNullOrBlank() && !sessionId.isNullOrBlank()) {
                        SessionNotificationReceiver.showPausedSession(
                            this,
                            kind = kind,
                            sessionId = sessionId,
                            title = title,
                            body = body,
                            resumeLabel = resumeLabel,
                        )
                    }
                    result.success(null)
                }

                "showLiveChronometer" -> {
                    val kind = call.argument<String>("kind")
                    val sessionId = call.argument<String>("sessionId")
                    val title = call.argument<String>("title") ?: "Active session"
                    val body = call.argument<String>("body") ?: ""
                    val whenWallMs = call.argument<Number>("whenWallMs")?.toLong()
                        ?: System.currentTimeMillis()
                    val countDown = call.argument<Boolean>("countDown") ?: false
                    if (!kind.isNullOrBlank() && !sessionId.isNullOrBlank()) {
                        SessionNotificationReceiver.showLiveChronometer(
                            this,
                            kind = kind,
                            sessionId = sessionId,
                            title = title,
                            body = body,
                            whenWallMs = whenWallMs,
                            countDown = countDown,
                        )
                    }
                    result.success(null)
                }

                "cancelLiveChronometer" -> {
                    val kind = call.argument<String>("kind")
                    val sessionId = call.argument<String>("sessionId")
                    if (!kind.isNullOrBlank() && !sessionId.isNullOrBlank()) {
                        SessionNotificationReceiver.cancelLive(this, kind, sessionId)
                    }
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val notificationPayload = intent.getStringExtra(
            EyeBreakNotificationReceiver.EXTRA_NOTIFICATION_PAYLOAD,
        )
        if (!notificationPayload.isNullOrEmpty()) {
            val eventId = enqueueNotificationTap(notificationPayload)
            if (eventId != null) {
                intent.removeExtra(EyeBreakNotificationReceiver.EXTRA_NOTIFICATION_PAYLOAD)
                eyeBreakChannel?.invokeMethod(
                    "onNotificationTap",
                    mapOf("id" to eventId, "payload" to notificationPayload),
                )
            }
        }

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

    @Synchronized
    private fun enqueueNotificationTap(payload: String): String? {
        if (payload.isBlank()) return null
        val id = "${System.currentTimeMillis()}_${System.nanoTime()}"
        val prefs = getSharedPreferences(
            EyeBreakNotificationReceiver.PREFS_NAME,
            Context.MODE_PRIVATE,
        )
        val raw = prefs.getString("pending_notification_taps", "[]") ?: "[]"
        val queue = try {
            JSONArray(raw)
        } catch (_: Exception) {
            JSONArray()
        }
        queue.put(JSONObject().put("id", id).put("payload", payload))
        val saved = prefs.edit().putString("pending_notification_taps", queue.toString()).commit()
        if (!saved) {
            Log.e("MainActivity", "Could not persist notification tap: $payload")
            return null
        }
        return id
    }

    @Synchronized
    private fun peekPendingNotificationTaps(): List<Map<String, String>> {
        val prefs = getSharedPreferences(
            EyeBreakNotificationReceiver.PREFS_NAME,
            Context.MODE_PRIVATE,
        )
        val raw = prefs.getString("pending_notification_taps", "[]") ?: "[]"
        val queue = try {
            JSONArray(raw)
        } catch (_: Exception) {
            JSONArray()
        }
        // Migrate the one-item queue used by the previous app version. This
        // keeps an unconsumed tap across an in-place update.
        val legacyPayload = prefs.getString("pending_notification_payload", null)
        if (!legacyPayload.isNullOrBlank()) {
            val legacyId = "${System.currentTimeMillis()}_${System.nanoTime()}_legacy"
            queue.put(JSONObject().put("id", legacyId).put("payload", legacyPayload))
            val migrated = prefs.edit()
                .putString("pending_notification_taps", queue.toString())
                .remove("pending_notification_payload")
                .commit()
            if (!migrated) {
                Log.e("MainActivity", "Could not migrate pending notification tap")
            }
        }
        return (0 until queue.length()).mapNotNull { index ->
            val entry = queue.optJSONObject(index) ?: return@mapNotNull null
            val id = entry.optString("id").takeIf { it.isNotBlank() }
                ?: return@mapNotNull null
            val payload = entry.optString("payload").takeIf { it.isNotBlank() }
                ?: return@mapNotNull null
            mapOf("id" to id, "payload" to payload)
        }
    }

    @Synchronized
    private fun ackNotificationTap(id: String): Boolean {
        val prefs = getSharedPreferences(
            EyeBreakNotificationReceiver.PREFS_NAME,
            Context.MODE_PRIVATE,
        )
        val raw = prefs.getString("pending_notification_taps", "[]") ?: "[]"
        val queue = try {
            JSONArray(raw)
        } catch (_: Exception) {
            JSONArray()
        }
        val remaining = JSONArray()
        for (index in 0 until queue.length()) {
            val entry = queue.optJSONObject(index) ?: continue
            if (entry.optString("id") != id) remaining.put(entry)
        }
        return prefs.edit()
            .putString("pending_notification_taps", remaining.toString())
            .commit()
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
