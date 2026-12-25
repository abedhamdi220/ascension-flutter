package com.example.game

import android.Manifest
import android.app.AlarmManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel


/**
 * Older session-notification PendingIntents used a custom data URI only to
 * distinguish PendingIntent instances. It is not a navigation deep link. Strip
 * that URI before FlutterActivity sees the Intent, while preserving the payload
 * extra so MainActivity can enqueue and acknowledge the notification tap.
 */
internal fun sanitizeSessionNotificationIntent(incoming: Intent): Intent {
    val data = incoming.data ?: return incoming
    if (data.scheme != "ascension" || data.host != "session-notification") {
        return incoming
    }
    return Intent(incoming).apply { this.data = null }
}

class MainActivity : FlutterActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        // Sanitize legacy notification Intents before FlutterActivity reads the
        // initial route from Intent.data. The payload extra remains available
        // to configureFlutterEngine and the native tap queue.
        intent?.let { setIntent(sanitizeSessionNotificationIntent(it)) }
        super.onCreate(savedInstanceState)
        SystemNavigationBarPolicy.configureEdgeToEdge(window)
    }

    override fun onPostResume() {
        super.onPostResume()
        // Re-apply insets/contrast policy after resume and restore the last app
        // theme's navigation appearance if Android changed the window flags.
        SystemNavigationBarPolicy.configureEdgeToEdge(window)
        isDarkNavigationBar?.let { isDark ->
            SystemNavigationBarPolicy.applyNavigationBarTheme(window, isDark)
        }
    }

    private val widgetChannelName = "com.example.game/home_widget"
    private val eyeBreakChannelName = "com.example.game/eye_break_notification"
    private val sessionNotificationChannelName = "com.example.game/session_notification"
    private val systemUiChannelName = "com.example.game/system_ui"
    private val notificationPermissionRequestCode = 4301

    private var widgetChannel: MethodChannel? = null
    private var eyeBreakChannel: MethodChannel? = null
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var isDarkNavigationBar: Boolean? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            systemUiChannelName,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "applyNavigationBarTheme" -> {
                    val isDark = call.argument<Boolean>("isDark") ?: false
                    isDarkNavigationBar = isDark
                    SystemNavigationBarPolicy.applyNavigationBarTheme(window, isDark)
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
        // Reopening from Recents redelivers the original intent. Drop its
        // one-shot extras so an old Pause/Finish tap is not executed again.
        if ((intent?.flags ?: 0) and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) {
            intent?.removeExtra(AscensionFocusWidgetProvider.EXTRA_WIDGET_ACTION)
            intent?.removeExtra(EyeBreakNotificationReceiver.EXTRA_NOTIFICATION_PAYLOAD)
        }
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

                    "getAutomaticBreakDueCreatedAtMs" -> {
                        val createdAt = EyeBreakNotificationReceiver
                            .getAutomaticBreakDueCreatedAtMs(this)
                        result.success(createdAt.takeIf { it > 0L })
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
                        result.success(scheduleEyeBreakAlarm(delaySeconds))
                    }

                    "setEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: true
                        result.success(EyeBreakNotificationReceiver.setEnabled(this, enabled))
                    }

                    "cancelAlarmOnly" -> {
                        result.success(cancelEyeBreakAlarm())
                    }

                    "cancelNotification" -> {
                        result.success(EyeBreakNotificationReceiver.cancelNotification(this))
                    }

                    "cancel" -> {
                        val alarmCanceled = cancelEyeBreakAlarm()
                        val notificationCanceled = EyeBreakNotificationReceiver.cancelNotification(this)
                        // Do not erase the durable break obligation unless both
                        // native delivery paths were successfully canceled.
                        val cleared = if (alarmCanceled && notificationCanceled) {
                            EyeBreakNotificationReceiver.clearBreakDue(this)
                        } else {
                            false
                        }
                        result.success(alarmCanceled && notificationCanceled && cleared)
                    }

                    "showNow" -> {
                        val isRecovery = call.argument<Boolean>("isRecovery")
                            ?: EyeBreakNotificationReceiver.isRecoveryBreakDue(this)
                        result.success(
                            EyeBreakNotificationReceiver.showNotification(this, isRecovery = isRecovery),
                        )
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
                "setFeatureEnabled" -> {
                    val feature = call.argument<String>("feature")
                    if (feature.isNullOrBlank()) {
                        result.success(false)
                    } else {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val restore = call.argument<Boolean>("restore") ?: true
                        result.success(
                            SessionNotificationReceiver.setFeatureEnabled(
                                context = this,
                                feature = feature,
                                enabled = enabled,
                                restore = restore,
                            ),
                        )
                    }
                }

                "areNotificationsEnabled" -> {
                    result.success(SessionNotificationReceiver.areNotificationsEnabled(this))
                }

                "canScheduleExactAlarms" -> {
                    val canExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        val alarmManager = getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                        alarmManager?.canScheduleExactAlarms() ?: false
                    } else {
                        true
                    }
                    result.success(canExact)
                }

                "openExactAlarmSettings" -> {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
                        result.success(false)
                    } else {
                        val exactIntent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                            data = android.net.Uri.fromParts("package", packageName, null)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        try {
                            startActivity(exactIntent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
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

                "notifySpendTargetReached" -> {
                    val sessionId = call.argument<String>("sessionId")
                    val itemName = call.argument<String>("itemName")
                    val delivered = if (!sessionId.isNullOrBlank() && !itemName.isNullOrBlank()) {
                        SessionNotificationReceiver.notifySpendTargetReached(
                            context = this,
                            sessionId = sessionId,
                            itemName = itemName,
                        )
                    } else {
                        false
                    }
                    result.success(delivered)
                }

                "scheduleSession" -> {
                    val kind = call.argument<String>("kind")
                    val sessionId = call.argument<String>("sessionId")
                    val delaySeconds = call.argument<Int>("delaySeconds") ?: 0
                    val title = call.argument<String>("title")
                    val body = call.argument<String>("body")
                    val ok = if (!kind.isNullOrBlank() && !sessionId.isNullOrBlank()) {
                        SessionNotificationReceiver.schedule(
                            this,
                            kind = kind,
                            sessionId = sessionId,
                            delaySeconds = delaySeconds,
                            title = title,
                            body = body,
                        )
                    } else {
                        false
                    }
                    result.success(ok)
                }

                "cancelSession" -> {
                    val kind = call.argument<String>("kind")
                    val sessionId = call.argument<String>("sessionId")
                    val ok = if (!kind.isNullOrBlank() && !sessionId.isNullOrBlank()) {
                        SessionNotificationReceiver.cancel(this, kind, sessionId)
                    } else {
                        false
                    }
                    result.success(ok)
                }

                "cancelAllSessions" -> {
                    result.success(SessionNotificationReceiver.cancelAll(this))
                }

                "reconcileSessions" -> {
                    val ok = SessionNotificationReceiver.reconcileActiveSessions(
                        context = this,
                        spendSessionId = call.argument<String>("spendSessionId"),
                        spendTargetSessionId = call.argument<String>("spendTargetSessionId"),
                        spendTargetDelaySeconds = call.argument<Number>("spendTargetDelaySeconds")?.toInt(),
                        spendTargetHeadsUpDelaySeconds =
                            call.argument<Number>("spendTargetHeadsUpDelaySeconds")?.toInt(),
                        spendItemName = call.argument<String>("spendItemName"),
                        spendCapDelaySeconds = call.argument<Number>("spendCapDelaySeconds")?.toInt(),
                        spendCapHeadsUpDelaySeconds =
                            call.argument<Number>("spendCapHeadsUpDelaySeconds")?.toInt(),
                        spendLiveWhenWallMs = call.argument<Number>("spendLiveWhenWallMs")?.toLong(),
                        spendLiveCountDown = call.argument<Boolean>("spendLiveCountDown") ?: false,
                        spendPausedSessionId = call.argument<String>("spendPausedSessionId"),
                        spendResumeAsContinue = call.argument<Boolean>("spendResumeAsContinue") ?: false,
                        chessSessionId = call.argument<String>("chessSessionId"),
                        chessPausedSessionId = call.argument<String>("chessPausedSessionId"),
                        chessCheckInDelaySeconds = call.argument<Number>("chessCheckInDelaySeconds")?.toInt(),
                        chessCapDelaySeconds = call.argument<Number>("chessCapDelaySeconds")?.toInt(),
                        chessCapHeadsUpDelaySeconds =
                            call.argument<Number>("chessCapHeadsUpDelaySeconds")?.toInt(),
                        chessLiveWhenWallMs = call.argument<Number>("chessLiveWhenWallMs")?.toLong(),
                        skillSessionId = call.argument<String>("skillSessionId"),
                        skillPausedSessionId = call.argument<String>("skillPausedSessionId"),
                        skillCapDelaySeconds = call.argument<Number>("skillCapDelaySeconds")?.toInt(),
                        skillCapHeadsUpDelaySeconds =
                            call.argument<Number>("skillCapHeadsUpDelaySeconds")?.toInt(),
                        skillName = call.argument<String>("skillName"),
                        skillLiveWhenWallMs = call.argument<Number>("skillLiveWhenWallMs")?.toLong(),
                    )
                    result.success(ok)
                }

                "showPausedSession" -> {
                    val kind = call.argument<String>("kind")
                    val sessionId = call.argument<String>("sessionId")
                    val title = call.argument<String>("title") ?: "Session paused"
                    val body = call.argument<String>("body") ?: "Resume when you are ready."
                    val resumeLabel = call.argument<String>("resumeLabel") ?: "Resume"
                    val ok = if (!kind.isNullOrBlank() && !sessionId.isNullOrBlank()) {
                        SessionNotificationReceiver.showPausedSession(
                            this,
                            kind = kind,
                            sessionId = sessionId,
                            title = title,
                            body = body,
                            resumeLabel = resumeLabel,
                        )
                    } else {
                        false
                    }
                    result.success(ok)
                }

                "showLiveChronometer" -> {
                    val kind = call.argument<String>("kind")
                    val sessionId = call.argument<String>("sessionId")
                    val title = call.argument<String>("title") ?: "Active session"
                    val body = call.argument<String>("body") ?: ""
                    val whenWallMs = call.argument<Number>("whenWallMs")?.toLong()
                        ?: System.currentTimeMillis()
                    val countDown = call.argument<Boolean>("countDown") ?: false
                    val ok = if (!kind.isNullOrBlank() && !sessionId.isNullOrBlank()) {
                        SessionNotificationReceiver.showLiveChronometer(
                            this,
                            kind = kind,
                            sessionId = sessionId,
                            title = title,
                            body = body,
                            whenWallMs = whenWallMs,
                            countDown = countDown,
                        )
                    } else {
                        false
                    }
                    result.success(ok)
                }

                "cancelLiveChronometer" -> {
                    val kind = call.argument<String>("kind")
                    val sessionId = call.argument<String>("sessionId")
                    val ok = if (!kind.isNullOrBlank() && !sessionId.isNullOrBlank()) {
                        SessionNotificationReceiver.cancelLive(this, kind, sessionId)
                    } else {
                        false
                    }
                    result.success(ok)
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        // FlutterActivity forwards Intent.data to Navigator before app-level
        // routing can inspect it. Strip only our legacy notification URI first.
        val safeIntent = sanitizeSessionNotificationIntent(intent)
        super.onNewIntent(safeIntent)
        setIntent(safeIntent)
        val notificationPayload = safeIntent.getStringExtra(
            EyeBreakNotificationReceiver.EXTRA_NOTIFICATION_PAYLOAD,
        )
        if (!notificationPayload.isNullOrEmpty()) {
            val eventId = enqueueNotificationTap(notificationPayload)
            if (eventId != null) {
                safeIntent.removeExtra(EyeBreakNotificationReceiver.EXTRA_NOTIFICATION_PAYLOAD)
                eyeBreakChannel?.invokeMethod(
                    "onNotificationTap",
                    mapOf("id" to eventId, "payload" to notificationPayload),
                )
            }
        }

        val action = extractWidgetAction(safeIntent) ?: return
        // Persist first with a unique ID so events arriving before Dart registers
        // its MethodCallHandler (or before Navigator accepts) are never lost.
        val id = enqueueWidgetAction(action) ?: return
        safeIntent.removeExtra(AscensionFocusWidgetProvider.EXTRA_WIDGET_ACTION)
        widgetChannel?.invokeMethod(
            "onWidgetAction",
            mapOf("id" to id, "action" to action),
        )
    }

    private fun enqueueNotificationTap(payload: String): String? =
        NotificationTapQueueStore.enqueue(this, payload)

    @Synchronized
    private fun peekPendingNotificationTaps(): List<Map<String, String>> =
        NotificationTapQueueStore.peek(this)

    @Synchronized
    private fun ackNotificationTap(id: String): Boolean =
        NotificationTapQueueStore.acknowledge(this, id)

    private fun enqueueWidgetAction(action: String): String? =
        WidgetActionQueueStore.enqueue(this, action)

    private fun peekWidgetActions(): List<Map<String, String>> =
        WidgetActionQueueStore.peek(this)

    private fun ackWidgetAction(id: String): Boolean =
        WidgetActionQueueStore.acknowledge(this, id)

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

    private fun scheduleEyeBreakAlarm(delaySeconds: Int): Boolean =
        EyeBreakNotificationReceiver.scheduleAlarm(this, delaySeconds)

    private fun cancelEyeBreakAlarm(): Boolean =
        EyeBreakNotificationReceiver.cancelAlarm(this)
}
