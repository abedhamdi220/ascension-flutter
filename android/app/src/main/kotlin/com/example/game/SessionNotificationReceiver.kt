package com.example.game

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import java.security.MessageDigest
import java.util.concurrent.atomic.AtomicLong

/**
 * Receives scheduled session alarms and owns the durable native notification
 * state needed to rebuild alarms/live chronometers after a device restart.
 */
class SessionNotificationReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val kind = intent.getStringExtra(EXTRA_KIND) ?: return
        val sessionId = intent.getStringExtra(EXTRA_SESSION_ID) ?: return
        val incomingToken = intent.getStringExtra(EXTRA_TRIGGER_TOKEN)
        val storedToken = getTriggerToken(context, kind)
        // Verify BOTH session ownership AND generation token so a stale alarm
        // from before a cancel or Pause/Resume on the same sessionId is ignored
        // without touching the newer schedule's state.
        if (getOwnerSessionId(context, kind) != sessionId) return
        if (incomingToken.isNullOrBlank() || storedToken.isNullOrBlank() || incomingToken != storedToken) {
            return
        }

        val title = intent.getStringExtra(EXTRA_TITLE) ?: defaultTitleFor(kind)
        val body = intent.getStringExtra(EXTRA_BODY) ?: defaultBodyFor(kind)
        // Keep the due record when notifications are disabled. The next app
        // resume can retry delivery after the user re-enables the channel.
        if (showNotification(
                context = context,
                kind = kind,
                sessionId = sessionId,
                title = title,
                body = body,
            )) {
            clearScheduledStateIfMatching(context, kind, incomingToken)
        }
    }

    companion object {
        const val KIND_SPEND_TARGET = "spend_target"
        const val KIND_SPEND_CAP = "spend_cap"
        const val KIND_CHESS_CHECK_IN = "chess_check_in"
        const val KIND_CHESS_CAP = "chess_cap"
        const val KIND_SKILL_CAP = "skill_cap"
        const val KIND_SPEND_TARGET_HEADS_UP = "spend_target_heads_up"
        const val KIND_SPEND_CAP_HEADS_UP = "spend_cap_heads_up"
        const val KIND_CHESS_CAP_HEADS_UP = "chess_cap_heads_up"
        const val KIND_SKILL_CAP_HEADS_UP = "skill_cap_heads_up"

        const val LIVE_CHANNEL_ID = "ascension_live_session"
        // A new channel ID is intentional: Android locks channel vibration
        // settings after creation, so existing installs need a fresh channel
        // to receive the completion vibration without changing early reminders.
        const val SPEND_COMPLETION_CHANNEL_ID = "ascension_spend_completion_v2"
        const val LIVE_SPEND = "spend_live"
        const val LIVE_CHESS = "chess_live"
        const val LIVE_SKILL = "skill_live"

        const val EXTRA_KIND = "session_notification_kind"
        const val EXTRA_SESSION_ID = "session_notification_session_id"
        const val EXTRA_TITLE = "session_notification_title"
        const val EXTRA_BODY = "session_notification_body"
        const val EXTRA_TRIGGER_TOKEN = "session_notification_trigger_token"

        private const val PREFS_NAME = "ascension_session_notification_state"
        private const val KEY_OWNER_PREFIX = "owner."
        private const val KEY_SCHEDULE_PREFIX = "schedule."
        private const val KEY_LIVE_PREFIX = "live."
        private const val KEY_FEATURE_ENABLED_PREFIX = "feature_enabled."
        private const val KEY_DELIVERED_SESSION_PREFIX = "delivered."
        private const val KEY_TOKEN_SEQ = "schedule_token_seq"
        private val SPEND_COMPLETION_VIBRATION_PATTERN = longArrayOf(0L, 240L, 140L, 240L)
        private const val SPEND_TARGET_HEADS_UP_LEAD_MS = 5L * 60L * 1000L
        private const val SESSION_CAP_HEADS_UP_LEAD_MS = 15L * 60L * 1000L
        private const val RECONCILE_TRIGGER_DRIFT_TOLERANCE_MS = 5_000L
        private const val RECONCILE_LIVE_DRIFT_TOLERANCE_MS = 2_000L
        private val processTokenSequence = AtomicLong(0L)

        private data class Spec(
            val channelId: String,
            val channelName: String,
            val channelDescription: String,
            val notificationId: Int,
            val requestCode: Int,
            val payloadType: String,
            val vibrationPattern: LongArray? = null,
        )

        private fun specFor(kind: String): Spec? = when (kind) {
            KIND_SPEND_TARGET -> Spec(
                channelId = SPEND_COMPLETION_CHANNEL_ID,
                channelName = "Spend Session Completion",
                channelDescription = "Alerts when a Spend session reaches its selected target.",
                notificationId = 4301,
                requestCode = 4302,
                payloadType = "spend_session",
                vibrationPattern = SPEND_COMPLETION_VIBRATION_PATTERN,
            )
            KIND_SPEND_CAP -> Spec(
                channelId = SPEND_COMPLETION_CHANNEL_ID,
                channelName = "Spend Session Completion",
                channelDescription = "Alerts when a Spend session reaches the four-hour limit.",
                notificationId = 4303,
                requestCode = 4304,
                payloadType = "spend_session",
                vibrationPattern = SPEND_COMPLETION_VIBRATION_PATTERN,
            )
            KIND_SPEND_TARGET_HEADS_UP -> Spec(
                channelId = "ascension_spend_target",
                channelName = "Spend Session Alerts",
                channelDescription = "Warns you shortly before your Spend target is reached.",
                notificationId = 4305,
                requestCode = 4306,
                payloadType = "spend_session",
            )
            KIND_SPEND_CAP_HEADS_UP -> Spec(
                channelId = "ascension_spend_target",
                channelName = "Spend Session Alerts",
                channelDescription = "Warns you shortly before the Spend session time limit.",
                notificationId = 4307,
                requestCode = 4308,
                payloadType = "spend_session",
            )
            KIND_CHESS_CHECK_IN -> Spec(
                channelId = "ascension_chess_session",
                channelName = "Chess Session Reminders",
                channelDescription = "Checks in during long external chess sessions.",
                notificationId = 4311,
                requestCode = 4312,
                payloadType = "chess_session",
            )
            KIND_CHESS_CAP -> Spec(
                channelId = "ascension_chess_session",
                channelName = "Chess Session Reminders",
                channelDescription = "Checks in during long external chess sessions.",
                notificationId = 4313,
                requestCode = 4314,
                payloadType = "chess_session",
            )
            KIND_CHESS_CAP_HEADS_UP -> Spec(
                channelId = "ascension_chess_session",
                channelName = "Chess Session Reminders",
                channelDescription = "Warns you shortly before the chess session time limit.",
                notificationId = 4315,
                requestCode = 4316,
                payloadType = "chess_session",
            )
            KIND_SKILL_CAP -> Spec(
                channelId = "ascension_skill_session",
                channelName = "Skill Session Alerts",
                channelDescription = "Notifies you when a practice session reaches its time cap.",
                notificationId = 4321,
                requestCode = 4322,
                payloadType = "skill_session",
            )
            KIND_SKILL_CAP_HEADS_UP -> Spec(
                channelId = "ascension_skill_session",
                channelName = "Skill Session Alerts",
                channelDescription = "Warns you shortly before the skill session time limit.",
                notificationId = 4323,
                requestCode = 4324,
                payloadType = "skill_session",
            )
            else -> null
        }

        private fun defaultTitleFor(kind: String): String = when (kind) {
            KIND_SPEND_TARGET -> "Spend target reached"
            KIND_SPEND_CAP -> "Spend session limit reached"
            KIND_CHESS_CHECK_IN -> "Still playing chess?"
            KIND_CHESS_CAP -> "Chess session cap reached"
            KIND_SKILL_CAP -> "Skill session cap reached"
            KIND_SPEND_TARGET_HEADS_UP -> "Spend target approaching"
            KIND_SPEND_CAP_HEADS_UP -> "Spend limit approaching"
            KIND_CHESS_CAP_HEADS_UP -> "Chess time limit approaching"
            KIND_SKILL_CAP_HEADS_UP -> "Practice time limit approaching"
            else -> "Session update"
        }

        private fun defaultBodyFor(kind: String): String = when (kind) {
            KIND_SPEND_TARGET -> "Return to Ascension to finish or continue your session."
            KIND_SPEND_CAP -> "The 4-hour limit was reached. Additional time is not counted."
            KIND_CHESS_CHECK_IN -> "Return to Ascension to finish your chess session."
            KIND_CHESS_CAP -> "Your 2-hour chess cap was reached. Return to save your reward."
            KIND_SKILL_CAP -> "Return to Ascension to save your practice session."
            KIND_SPEND_TARGET_HEADS_UP -> "Your Spend target is 5 minutes away."
            KIND_SPEND_CAP_HEADS_UP -> "Your 4-hour Spend limit is 15 minutes away."
            KIND_CHESS_CAP_HEADS_UP -> "Your 2-hour chess limit is 15 minutes away."
            KIND_SKILL_CAP_HEADS_UP -> "Your 4-hour practice limit is 15 minutes away."
            else -> "Open Ascension to check your active session."
        }

        private fun preferences(context: Context) =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        private fun ownerKey(kind: String) = "$KEY_OWNER_PREFIX$kind"
        private fun scheduledKey(kind: String, field: String) = "$KEY_SCHEDULE_PREFIX$kind.$field"
        private fun liveKey(kind: String, field: String) = "$KEY_LIVE_PREFIX$kind.$field"
        private fun featureEnabledKey(feature: String) =
            "$KEY_FEATURE_ENABLED_PREFIX$feature"
        private fun deliveredSessionKey(kind: String) =
            "$KEY_DELIVERED_SESSION_PREFIX$kind.session_id"

        private fun isCompletionKind(kind: String): Boolean =
            kind == KIND_SPEND_TARGET || kind == KIND_SPEND_CAP

        private fun wasDeliveredForSession(context: Context, kind: String, sessionId: String): Boolean =
            isCompletionKind(kind) &&
                preferences(context).getString(deliveredSessionKey(kind), null) == sessionId

        private fun featureForKind(kind: String): String? = when (kind) {
            KIND_SPEND_TARGET, KIND_SPEND_CAP, KIND_SPEND_TARGET_HEADS_UP,
            KIND_SPEND_CAP_HEADS_UP, LIVE_SPEND -> "spend"
            KIND_CHESS_CHECK_IN, KIND_CHESS_CAP, KIND_CHESS_CAP_HEADS_UP, LIVE_CHESS -> "chess"
            KIND_SKILL_CAP, KIND_SKILL_CAP_HEADS_UP, LIVE_SKILL -> "skill"
            else -> null
        }

        private fun isFeatureEnabled(context: Context, kind: String): Boolean {
            val feature = featureForKind(kind) ?: return true
            return preferences(context).getBoolean(featureEnabledKey(feature), true)
        }

        private fun scheduledKindsForFeature(feature: String): List<String>? = when (feature) {
            "spend" -> listOf(
                KIND_SPEND_TARGET, KIND_SPEND_CAP,
                KIND_SPEND_TARGET_HEADS_UP, KIND_SPEND_CAP_HEADS_UP,
            )
            "chess" -> listOf(KIND_CHESS_CHECK_IN, KIND_CHESS_CAP, KIND_CHESS_CAP_HEADS_UP)
            "skill" -> listOf(KIND_SKILL_CAP, KIND_SKILL_CAP_HEADS_UP)
            else -> null
        }

        private fun liveKindForFeature(feature: String): String? = when (feature) {
            "spend" -> LIVE_SPEND
            "chess" -> LIVE_CHESS
            "skill" -> LIVE_SKILL
            else -> null
        }

        /**
         * Updates a feature-level switch without deleting its durable session,
         * alarm owner, due time, or live-timer snapshot. Those records let the
         * feature be restored when the user turns notifications back on.
         */
        fun setFeatureEnabled(
            context: Context,
            feature: String,
            enabled: Boolean,
            restore: Boolean,
        ): Boolean {
            val scheduledKinds = scheduledKindsForFeature(feature) ?: return false
            val liveKind = liveKindForFeature(feature) ?: return false
            val saved = preferences(context).edit()
                .putBoolean(featureEnabledKey(feature), enabled)
                .commit()
            if (!saved) return false

            var allOk = true
            if (enabled) {
                if (restore) {
                    scheduledKinds.forEach { kind ->
                        allOk = restoreScheduled(context, kind) && allOk
                    }
                    allOk = restoreLive(context, liveKind) && allOk
                }
            } else {
                scheduledKinds.forEach { kind ->
                    allOk = hideScheduledDelivery(context, kind) && allOk
                }
                allOk = hideLiveDelivery(context, liveKind) && allOk
            }
            return allOk
        }

        private fun hideScheduledDelivery(context: Context, kind: String): Boolean {
            val spec = specFor(kind) ?: return false
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                ?: return false
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as? NotificationManager ?: return false
            // PendingIntent identity does not include extras, so the stable
            // kind/requestCode is enough to cancel the alarm while preserving
            // the saved owner and trigger timestamp for a later restore.
            return try {
                alarmManager.cancel(
                    pendingIntent(
                        context,
                        kind,
                        spec,
                        sessionId = getOwnerSessionId(context, kind).orEmpty(),
                        title = "",
                        body = "",
                    ),
                )
                manager.cancel(spec.notificationId)
                true
            } catch (_: Exception) {
                false
            }
        }

        private fun hideLiveDelivery(context: Context, kind: String): Boolean {
            val notificationId = liveNotificationId(kind) ?: return false
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as? NotificationManager ?: return false
            // Keep live session metadata; only hide the visible notification.
            return try {
                manager.cancel(notificationId)
                true
            } catch (_: Exception) {
                false
            }
        }

        fun getOwnerSessionId(context: Context, kind: String): String? =
            preferences(context).getString(ownerKey(kind), null)

        fun getTriggerToken(context: Context, kind: String): String? =
            preferences(context).getString(scheduledKey(kind, "trigger_token"), null)
                ?.takeIf { it.isNotBlank() }

        private fun nextTriggerToken(context: Context, kind: String): Pair<String, Long> {
            val nextSeq = preferences(context).getLong(KEY_TOKEN_SEQ, 0L) + 1L
            val procSeq = processTokenSequence.incrementAndGet()
            return "${kind}_${System.currentTimeMillis()}_${nextSeq}_$procSeq" to nextSeq
        }

        fun areNotificationsEnabled(context: Context): Boolean =
            NotificationManagerCompat.from(context).areNotificationsEnabled()

        private fun canPostToChannel(context: Context, channelId: String): Boolean {
            if (!areNotificationsEnabled(context)) return false
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return true
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as NotificationManager
            val channel = manager.getNotificationChannel(channelId) ?: return true
            return channel.importance != NotificationManager.IMPORTANCE_NONE
        }

        private fun ensureChannel(context: Context, spec: Spec) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as NotificationManager
            if (manager.getNotificationChannel(spec.channelId) != null) return
            manager.createNotificationChannel(
                NotificationChannel(
                    spec.channelId,
                    spec.channelName,
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = spec.channelDescription
                    spec.vibrationPattern?.let { pattern ->
                        enableVibration(true)
                        vibrationPattern = pattern
                    }
                },
            )
        }

        private fun ensureLiveChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as NotificationManager
            if (manager.getNotificationChannel(LIVE_CHANNEL_ID) != null) return
            manager.createNotificationChannel(
                NotificationChannel(
                    LIVE_CHANNEL_ID,
                    "Active Session Timer",
                    NotificationManager.IMPORTANCE_LOW,
                ).apply {
                    description = "Displays a live timer while a session is active."
                    setShowBadge(false)
                },
            )
        }

        private fun payloadFor(type: String, sessionId: String, action: String? = null): String {
            if (action == null) return "$type|$sessionId"
            return "$type|${Uri.encode(sessionId)}|!action=$action"
        }

        /**
         * Builds an explicit activity intent for a notification action without
         * using Intent.data. Flutter's Android embedding forwards data URIs to
         * Navigator as route information; these actions are already handled by
         * the durable native notification-tap queue and are not app deep links.
         * A payload fingerprint in the action keeps PendingIntent identity
         * session-specific even though extras are not part of that identity.
         */
        internal fun createSessionActionIntent(
            context: Context,
            payload: String,
        ): Intent {
            val fingerprint = MessageDigest.getInstance("SHA-256")
                .digest(payload.toByteArray(Charsets.UTF_8))
                .joinToString("") { byte -> "%02x".format(byte.toInt() and 0xff) }
            return Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                action = "${context.packageName}.action.SESSION_NOTIFICATION.$fingerprint"
                putExtra(EyeBreakNotificationReceiver.EXTRA_NOTIFICATION_PAYLOAD, payload)
            }
        }

        private fun actionPendingIntent(
            context: Context,
            requestCode: Int,
            payload: String,
        ): PendingIntent {
            val intent = createSessionActionIntent(context, payload)
            return PendingIntent.getActivity(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        private fun addSessionAction(
            builder: NotificationCompat.Builder,
            context: Context,
            requestBase: Int,
            payloadType: String,
            sessionId: String,
            action: String,
            label: String,
        ) {
            builder.addAction(
                0,
                label,
                actionPendingIntent(
                    context,
                    requestBase + when (action) {
                        "pause" -> 11
                        "resume" -> 12
                        "finish" -> 13
                        "open" -> 14
                        else -> 19
                    },
                    payloadFor(payloadType, sessionId, action),
                ),
            )
        }

        private fun pendingIntent(
            context: Context,
            kind: String,
            spec: Spec,
            sessionId: String,
            title: String,
            body: String,
            triggerToken: String = "",
        ): PendingIntent {
            val intent = Intent(context, SessionNotificationReceiver::class.java).apply {
                putExtra(EXTRA_KIND, kind)
                putExtra(EXTRA_SESSION_ID, sessionId)
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_BODY, body)
                if (triggerToken.isNotBlank()) {
                    putExtra(EXTRA_TRIGGER_TOKEN, triggerToken)
                }
            }
            return PendingIntent.getBroadcast(
                context,
                spec.requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        /**
         * Ensures the Spend target completion alert is visible immediately
         * after Flutter durably pauses the session. The delivered-session
         * marker makes this safe when the AlarmManager receiver won the race
         * while the app was in the background.
         */
        fun notifySpendTargetReached(
            context: Context,
            sessionId: String,
            itemName: String,
        ): Boolean {
            if (sessionId.isBlank() || itemName.isBlank()) return false
            val headsUpCancelled = cancel(context, KIND_SPEND_TARGET_HEADS_UP, sessionId)
            if (wasDeliveredForSession(context, KIND_SPEND_TARGET, sessionId)) {
                return headsUpCancelled
            }
            val scheduled = schedule(
                context = context,
                kind = KIND_SPEND_TARGET,
                sessionId = sessionId,
                delaySeconds = 0,
                title = "Spend target reached",
                body = "$itemName reached its target. Return to finish or continue.",
            )
            return scheduled && headsUpCancelled
        }

        /** Replaces the pending alarm/notification for this kind with a new owner and generation token. */
        fun schedule(
            context: Context,
            kind: String,
            sessionId: String,
            delaySeconds: Int,
            title: String? = null,
            body: String? = null,
        ): Boolean {
            val spec = specFor(kind) ?: return false
            if (sessionId.isBlank()) return false
            if (wasDeliveredForSession(context, kind, sessionId)) return true
            if (!cancelCurrent(context, kind, spec)) return false

            val resolvedTitle = title?.takeIf { it.isNotBlank() } ?: defaultTitleFor(kind)
            val resolvedBody = body?.takeIf { it.isNotBlank() } ?: defaultBodyFor(kind)
            val triggerWallMs = System.currentTimeMillis() +
                (delaySeconds.coerceAtLeast(0).toLong() * 1000L)
            val (triggerToken, nextSeq) = nextTriggerToken(context, kind)
            val saved = preferences(context).edit()
                .putString(ownerKey(kind), sessionId)
                .putLong(scheduledKey(kind, "trigger_wall_ms"), triggerWallMs)
                .putString(scheduledKey(kind, "trigger_token"), triggerToken)
                .putLong(KEY_TOKEN_SEQ, nextSeq)
                .putString(scheduledKey(kind, "title"), resolvedTitle)
                .putString(scheduledKey(kind, "body"), resolvedBody)
                .commit()
            if (!saved) {
                // Do not leave an owner-only record that looks like a delivered
                // reminder. A later reconciliation must be able to rebuild it.
                preferences(context).edit().remove(ownerKey(kind)).commit()
                return false
            }
            // Keep the persisted trigger even while disabled. Re-enabling the
            // feature can then deliver an already-due reminder immediately.
            if (!isFeatureEnabled(context, kind)) return true

            if (delaySeconds <= 0) {
                if (showNotification(context, kind, sessionId, resolvedTitle, resolvedBody)) {
                    clearScheduledStateIfMatching(context, kind, triggerToken)
                }
                return true
            }
            return armScheduledAlarm(
                context = context,
                kind = kind,
                sessionId = sessionId,
                triggerWallMs = triggerWallMs,
                title = resolvedTitle,
                body = resolvedBody,
                spec = spec,
                triggerToken = triggerToken,
            )
        }

        private fun armScheduledAlarm(
            context: Context,
            kind: String,
            sessionId: String,
            triggerWallMs: Long,
            title: String,
            body: String,
            spec: Spec,
            triggerToken: String,
        ): Boolean {
            if (!isFeatureEnabled(context, kind)) return true
            if (getOwnerSessionId(context, kind) != sessionId) return true
            if (triggerToken.isBlank() || getTriggerToken(context, kind) != triggerToken) return true
            val remainingMs = triggerWallMs - System.currentTimeMillis()
            if (remainingMs <= 0L) {
                if (showNotification(context, kind, sessionId, title, body)) {
                    clearScheduledStateIfMatching(context, kind, triggerToken)
                }
                return true
            }
            ensureChannel(context, spec)
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                ?: return false
            val pending = pendingIntent(
                context,
                kind,
                spec,
                sessionId,
                title,
                body,
                triggerToken = triggerToken,
            )
            val triggerAtElapsed = SystemClock.elapsedRealtime() + remainingMs
            val canScheduleExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                alarmManager.canScheduleExactAlarms()
            } else {
                true
            }
            return try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    if (canScheduleExact) {
                        try {
                            alarmManager.setExactAndAllowWhileIdle(
                                AlarmManager.ELAPSED_REALTIME_WAKEUP,
                                triggerAtElapsed,
                                pending,
                            )
                        } catch (_: SecurityException) {
                            // Exact-alarm access can be revoked between the check
                            // and the call. Fall back instead of losing the alarm.
                            alarmManager.setAndAllowWhileIdle(
                                AlarmManager.ELAPSED_REALTIME_WAKEUP,
                                triggerAtElapsed,
                                pending,
                            )
                        }
                    } else {
                        alarmManager.setAndAllowWhileIdle(
                            AlarmManager.ELAPSED_REALTIME_WAKEUP,
                            triggerAtElapsed,
                            pending,
                        )
                    }
                } else {
                    alarmManager.set(
                        AlarmManager.ELAPSED_REALTIME_WAKEUP,
                        triggerAtElapsed,
                        pending,
                    )
                }
                true
            } catch (_: Exception) {
                false
            }
        }

        private fun cancelCurrent(context: Context, kind: String, spec: Spec): Boolean {
            val ownerSessionId = getOwnerSessionId(context, kind).orEmpty()
            // Clear scheduled state & invalidate trigger token BEFORE cancelling
            // AlarmManager so any in-flight broadcast is immediately rejected.
            val cleared = clearScheduledState(context, kind)
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                ?: return false
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as? NotificationManager ?: return false
            return try {
                alarmManager.cancel(
                    pendingIntent(
                        context,
                        kind,
                        spec,
                        sessionId = ownerSessionId,
                        title = "",
                        body = "",
                    ),
                )
                manager.cancel(spec.notificationId)
                cleared
            } catch (_: Exception) {
                false
            }
        }

        private fun clearScheduledState(context: Context, kind: String): Boolean =
            preferences(context).edit()
                .remove(scheduledKey(kind, "trigger_wall_ms"))
                .remove(scheduledKey(kind, "trigger_token"))
                .remove(scheduledKey(kind, "title"))
                .remove(scheduledKey(kind, "body"))
                .commit()

        private fun clearScheduledStateIfMatching(
            context: Context,
            kind: String,
            expectedToken: String,
        ): Boolean {
            val currentToken = getTriggerToken(context, kind)
            if (currentToken.isNullOrBlank() || currentToken != expectedToken) return false
            return clearScheduledState(context, kind)
        }

        fun cancel(context: Context, kind: String, sessionId: String? = null): Boolean {
            val spec = specFor(kind) ?: return false
            val currentOwner = getOwnerSessionId(context, kind)
            // Safe no-op when a different session already owns this slot.
            if (sessionId != null && currentOwner != sessionId) return true
            val canceled = cancelCurrent(context, kind, spec)
            val editor = preferences(context).edit().remove(ownerKey(kind))
            if (isCompletionKind(kind)) editor.remove(deliveredSessionKey(kind))
            val ownerCleared = editor.commit()
            return canceled && ownerCleared
        }

        fun cancelAll(context: Context): Boolean {
            val results = listOf(
                cancel(context, KIND_SPEND_TARGET),
                cancel(context, KIND_SPEND_CAP),
                cancel(context, KIND_CHESS_CHECK_IN),
                cancel(context, KIND_CHESS_CAP),
                cancel(context, KIND_SKILL_CAP),
                cancel(context, KIND_SPEND_TARGET_HEADS_UP),
                cancel(context, KIND_SPEND_CAP_HEADS_UP),
                cancel(context, KIND_CHESS_CAP_HEADS_UP),
                cancel(context, KIND_SKILL_CAP_HEADS_UP),
                cancelLive(context, LIVE_SPEND),
                cancelLive(context, LIVE_CHESS),
                cancelLive(context, LIVE_SKILL),
            )
            return results.all { it }
        }

        fun showLiveChronometer(
            context: Context,
            kind: String,
            sessionId: String,
            title: String,
            body: String,
            whenWallMs: Long,
            countDown: Boolean,
        ): Boolean {
            val notificationId = liveNotificationId(kind) ?: return false
            if (sessionId.isBlank()) return false
            ensureLiveChannel(context)
            val persisted = preferences(context).edit()
                .putString(liveKey(kind, "session_id"), sessionId)
                .putString(liveKey(kind, "title"), title)
                .putString(liveKey(kind, "body"), body)
                .putLong(liveKey(kind, "when_wall_ms"), whenWallMs)
                .putBoolean(liveKey(kind, "count_down"), countDown)
                .putBoolean(liveKey(kind, "paused"), false)
                .remove(liveKey(kind, "resume_label"))
                .commit()
            if (!persisted) return false
            if (!isFeatureEnabled(context, kind) ||
                !canPostToChannel(context, LIVE_CHANNEL_ID)) return true

            val payloadType = livePayloadType(kind)
            val pendingOpen = actionPendingIntent(
                context,
                notificationId,
                payloadFor(payloadType, sessionId),
            )

            val builder = NotificationCompat.Builder(context, LIVE_CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_eye_break_notification)
                .setContentTitle(title)
                .setContentText(body)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setSilent(true)
                .setShowWhen(true)
                .setWhen(whenWallMs)
                .setUsesChronometer(true)
                .setPriority(NotificationCompat.PRIORITY_LOW)
                .setCategory(NotificationCompat.CATEGORY_PROGRESS)
                .setContentIntent(pendingOpen)

            when (kind) {
                LIVE_SPEND -> {
                    addSessionAction(builder, context, notificationId + 100, payloadType, sessionId, "pause", "Pause")
                    addSessionAction(builder, context, notificationId + 200, payloadType, sessionId, "finish", "Finish")
                }
                LIVE_CHESS -> {
                    addSessionAction(builder, context, notificationId + 100, payloadType, sessionId, "pause", "Pause")
                    addSessionAction(builder, context, notificationId + 200, payloadType, sessionId, "finish", "Finish")
                }
                LIVE_SKILL -> {
                    addSessionAction(builder, context, notificationId + 100, payloadType, sessionId, "pause", "Pause")
                    addSessionAction(builder, context, notificationId + 200, payloadType, sessionId, "finish", "Finish")
                }
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                builder.setChronometerCountDown(countDown)
            }

            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as? NotificationManager ?: return false
            try {
                manager.notify(notificationId, builder.build())
            } catch (_: SecurityException) {
                // Permission may be revoked after the preflight check. Keep the
                // live record so reconciliation can retry after permission returns.
            }
            return true
        }

        fun showPausedSession(
            context: Context,
            kind: String,
            sessionId: String,
            title: String,
            body: String,
            resumeLabel: String = "Resume",
        ): Boolean {
            val notificationId = liveNotificationId(kind) ?: return false
            if (sessionId.isBlank()) return false
            ensureLiveChannel(context)
            val saved = preferences(context).edit()
                .putString(liveKey(kind, "session_id"), sessionId)
                .putString(liveKey(kind, "title"), title)
                .putString(liveKey(kind, "body"), body)
                .putLong(liveKey(kind, "when_wall_ms"), 0L)
                .putBoolean(liveKey(kind, "count_down"), false)
                .putBoolean(liveKey(kind, "paused"), true)
                .putString(liveKey(kind, "resume_label"), resumeLabel)
                .commit()
            if (!saved) return false
            if (!isFeatureEnabled(context, kind) ||
                !canPostToChannel(context, LIVE_CHANNEL_ID)) return true

            val payloadType = livePayloadType(kind)
            val builder = NotificationCompat.Builder(context, LIVE_CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_eye_break_notification)
                .setContentTitle(title)
                .setContentText(body)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setSilent(true)
                .setPriority(NotificationCompat.PRIORITY_LOW)
                .setCategory(NotificationCompat.CATEGORY_STATUS)
                .setContentIntent(
                    actionPendingIntent(
                        context,
                        notificationId,
                        payloadFor(payloadType, sessionId),
                    ),
                )

            addSessionAction(
                builder,
                context,
                notificationId + 300,
                payloadType,
                sessionId,
                "resume",
                resumeLabel,
            )
            if (kind == LIVE_SPEND || kind == LIVE_CHESS || kind == LIVE_SKILL) {
                addSessionAction(builder, context, notificationId + 400, payloadType, sessionId, "finish", "Finish")
            }

            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as? NotificationManager ?: return false
            try {
                manager.notify(notificationId, builder.build())
            } catch (_: SecurityException) {
                // Keep the paused record so app reconciliation can restore it later.
            }
            return true
        }

        private fun liveNotificationId(kind: String): Int? = when (kind) {
            LIVE_SPEND -> 4401
            LIVE_CHESS -> 4402
            LIVE_SKILL -> 4403
            else -> null
        }

        private fun livePayloadType(kind: String): String = when (kind) {
            LIVE_SPEND -> "spend_session"
            LIVE_CHESS -> "chess_session"
            LIVE_SKILL -> "skill_session"
            else -> ""
        }

        fun cancelLive(context: Context, kind: String, sessionId: String? = null): Boolean {
            val notificationId = liveNotificationId(kind) ?: return false
            val currentSessionId = preferences(context).getString(
                liveKey(kind, "session_id"),
                null,
            )
            if (sessionId != null && currentSessionId != sessionId) return true
            val cleared = preferences(context).edit()
                .remove(liveKey(kind, "session_id"))
                .remove(liveKey(kind, "title"))
                .remove(liveKey(kind, "body"))
                .remove(liveKey(kind, "when_wall_ms"))
                .remove(liveKey(kind, "count_down"))
                .remove(liveKey(kind, "paused"))
                .remove(liveKey(kind, "resume_label"))
                .commit()
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as? NotificationManager ?: return false
            return try {
                manager.cancel(notificationId)
                cleared
            } catch (_: Exception) {
                false
            }
        }

        fun showNotification(
            context: Context,
            kind: String,
            sessionId: String,
            title: String,
            body: String,
        ): Boolean {
            val spec = specFor(kind) ?: return false
            if (sessionId.isBlank() || getOwnerSessionId(context, kind) != sessionId) {
                return false
            }
            // An early reminder is valid only while the corresponding target
            // alarm still belongs to the same session and remains in the future.
            val targetKind = headsUpTargetKind(kind)
            if (targetKind != null) {
                if (getOwnerSessionId(context, targetKind) != sessionId) return false
                val targetTriggerWallMs = preferences(context).getLong(
                    scheduledKey(targetKind, "trigger_wall_ms"),
                    0L,
                )
                if (targetTriggerWallMs <= System.currentTimeMillis()) return false
            }
            // A reached cap ends the live timer even when Android currently
            // blocks alert delivery. Keep the due alert record for a retry
            // after notification permission/channel access is restored.
            when (kind) {
                KIND_SPEND_TARGET -> {
                    cancel(context, KIND_SPEND_TARGET_HEADS_UP, sessionId)
                    // A countdown left running would go negative while the app
                    // is closed. Reconciliation rebuilds the timer on resume.
                    val prefs = preferences(context)
                    if (prefs.getBoolean(liveKey(LIVE_SPEND, "count_down"), false) &&
                        !prefs.getBoolean(liveKey(LIVE_SPEND, "paused"), false)
                    ) {
                        cancelLive(context, LIVE_SPEND, sessionId)
                    }
                }
                KIND_SPEND_CAP -> {
                    cancel(context, KIND_SPEND_CAP_HEADS_UP, sessionId)
                    cancelLive(context, LIVE_SPEND, sessionId)
                }
                KIND_CHESS_CAP -> {
                    cancel(context, KIND_CHESS_CAP_HEADS_UP, sessionId)
                    cancelLive(context, LIVE_CHESS, sessionId)
                }
                KIND_SKILL_CAP -> {
                    cancel(context, KIND_SKILL_CAP_HEADS_UP, sessionId)
                    cancelLive(context, LIVE_SKILL, sessionId)
                }
            }
            if (!isFeatureEnabled(context, kind)) return false
            ensureChannel(context, spec)
            if (!canPostToChannel(context, spec.channelId)) return false
            val payload = payloadFor(spec.payloadType, sessionId)
            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(EyeBreakNotificationReceiver.EXTRA_NOTIFICATION_PAYLOAD, payload)
            }
            val pendingOpen = PendingIntent.getActivity(
                context,
                spec.notificationId,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

            val builder = NotificationCompat.Builder(context, spec.channelId)
                .setSmallIcon(R.drawable.ic_eye_break_notification)
                .setContentTitle(title)
                .setContentText(body)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setOnlyAlertOnce(true)
                .setAutoCancel(true)
                .setContentIntent(pendingOpen)
            if (isCompletionKind(kind)) {
                builder.setCategory(NotificationCompat.CATEGORY_ALARM)
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                    spec.vibrationPattern?.let { pattern -> builder.setVibrate(pattern) }
                }
            }

            when (kind) {
                KIND_SPEND_TARGET -> {
                    addSessionAction(builder, context, spec.notificationId + 100, spec.payloadType, sessionId, "finish", "Finish")
                    addSessionAction(builder, context, spec.notificationId + 200, spec.payloadType, sessionId, "resume", "Continue")
                }
                KIND_SPEND_CAP -> {
                    addSessionAction(builder, context, spec.notificationId + 100, spec.payloadType, sessionId, "finish", "Finish")
                }
                KIND_CHESS_CHECK_IN, KIND_CHESS_CAP, KIND_SKILL_CAP -> {
                    addSessionAction(builder, context, spec.notificationId + 100, spec.payloadType, sessionId, "finish", "Finish")
                }
                KIND_SPEND_TARGET_HEADS_UP, KIND_SPEND_CAP_HEADS_UP,
                KIND_CHESS_CAP_HEADS_UP, KIND_SKILL_CAP_HEADS_UP -> Unit
            }
            val notification = builder.build()

            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as NotificationManager
            try {
                manager.notify(spec.notificationId, notification)
            } catch (_: SecurityException) {
                return false
            }
            if (isCompletionKind(kind)) {
                // Store after notify succeeds. If persistence fails, the
                // notification ID plus setOnlyAlertOnce still prevents a
                // replacement from alerting again while it remains active.
                preferences(context).edit()
                    .putString(deliveredSessionKey(kind), sessionId)
                    .commit()
            }
            return true
        }

        /**
         * Synchronizes native alarms/live timers with Flutter's authoritative
         * session snapshot after recovery or app resume. Existing delivered
         * reminders are preserved; missing records for active sessions rebuild.
         */
        fun reconcileActiveSessions(
            context: Context,
            spendSessionId: String?,
            spendTargetSessionId: String?,
            spendTargetDelaySeconds: Int?,
            spendTargetHeadsUpDelaySeconds: Int?,
            spendItemName: String?,
            spendCapDelaySeconds: Int?,
            spendCapHeadsUpDelaySeconds: Int?,
            spendLiveWhenWallMs: Long?,
            spendLiveCountDown: Boolean,
            spendPausedSessionId: String?,
            spendResumeAsContinue: Boolean,
            chessSessionId: String?,
            chessPausedSessionId: String?,
            chessCheckInDelaySeconds: Int?,
            chessCapDelaySeconds: Int?,
            chessCapHeadsUpDelaySeconds: Int?,
            chessLiveWhenWallMs: Long?,
            skillSessionId: String?,
            skillPausedSessionId: String?,
            skillCapDelaySeconds: Int?,
            skillCapHeadsUpDelaySeconds: Int?,
            skillName: String?,
            skillLiveWhenWallMs: Long?,
        ): Boolean {
            var allOk = true
            allOk = reconcileScheduled(
                context = context,
                kind = KIND_SPEND_TARGET,
                expectedSessionId = spendTargetSessionId,
                delaySeconds = spendTargetDelaySeconds,
                title = "Spend target reached",
                body = "${spendItemName ?: "Your activity"} reached its target. Return to finish or continue.",
            )
            allOk = reconcileScheduled(
                context = context,
                kind = KIND_SPEND_CAP,
                expectedSessionId = spendSessionId,
                delaySeconds = spendCapDelaySeconds,
                title = "Spend session limit reached",
                body = "The 4-hour limit for ${spendItemName ?: "this activity"} was reached. Additional time is not counted.",
            ) && allOk
            allOk = reconcileScheduled(
                context = context,
                kind = KIND_SPEND_TARGET_HEADS_UP,
                expectedSessionId = spendTargetSessionId.takeIf {
                    spendTargetHeadsUpDelaySeconds != null
                },
                delaySeconds = spendTargetHeadsUpDelaySeconds,
                title = "Spend target approaching",
                body = "${spendItemName ?: "Your activity"} is 5 minutes away from its target.",
            ) && allOk
            allOk = reconcileScheduled(
                context = context,
                kind = KIND_SPEND_CAP_HEADS_UP,
                expectedSessionId = spendSessionId.takeIf {
                    spendCapHeadsUpDelaySeconds != null
                },
                delaySeconds = spendCapHeadsUpDelaySeconds,
                title = "Spend limit approaching",
                body = "${spendItemName ?: "Your activity"} will reach its 4-hour limit in 15 minutes.",
            ) && allOk
            allOk = reconcileScheduled(
                context = context,
                kind = KIND_CHESS_CHECK_IN,
                expectedSessionId = chessSessionId,
                delaySeconds = chessCheckInDelaySeconds,
                title = "Still playing chess?",
                body = "Return to Ascension to finish your chess session.",
            ) && allOk
            allOk = reconcileScheduled(
                context = context,
                kind = KIND_CHESS_CAP,
                expectedSessionId = chessSessionId,
                delaySeconds = chessCapDelaySeconds,
                title = "Chess session cap reached",
                body = "Your 2-hour chess cap was reached. Return to save your reward.",
            ) && allOk
            allOk = reconcileScheduled(
                context = context,
                kind = KIND_CHESS_CAP_HEADS_UP,
                expectedSessionId = chessSessionId.takeIf {
                    chessCapHeadsUpDelaySeconds != null
                },
                delaySeconds = chessCapHeadsUpDelaySeconds,
                title = "Chess time limit approaching",
                body = "Your 2-hour chess limit is 15 minutes away.",
            ) && allOk
            allOk = reconcileScheduled(
                context = context,
                kind = KIND_SKILL_CAP,
                expectedSessionId = skillSessionId,
                delaySeconds = skillCapDelaySeconds,
                title = "Skill session cap reached",
                body = "${skillName ?: "Your skill session"} reached the 4-hour limit. Additional time is not counted.",
            ) && allOk
            allOk = reconcileScheduled(
                context = context,
                kind = KIND_SKILL_CAP_HEADS_UP,
                expectedSessionId = skillSessionId.takeIf {
                    skillCapHeadsUpDelaySeconds != null
                },
                delaySeconds = skillCapHeadsUpDelaySeconds,
                title = "Practice time limit approaching",
                body = "${skillName ?: "Your skill session"} will reach the 4-hour limit in 15 minutes.",
            ) && allOk

            allOk = reconcileLive(
                context = context,
                kind = LIVE_SPEND,
                expectedSessionId = spendPausedSessionId ?: spendSessionId.takeIf { spendLiveWhenWallMs != null },
                title = if (spendPausedSessionId != null) "Spend paused: ${spendItemName ?: "Activity"}" else "Spend: ${spendItemName ?: "Active session"}",
                body = if (spendPausedSessionId != null) "Your session is paused" else if (spendLiveCountDown) "Time remaining until target" else "Active Spend duration",
                whenWallMs = spendLiveWhenWallMs,
                countDown = spendLiveCountDown,
                paused = spendPausedSessionId != null,
                resumeLabel = if (spendResumeAsContinue) "Continue" else "Resume",
            ) && allOk
            allOk = reconcileLive(
                context = context,
                kind = LIVE_CHESS,
                expectedSessionId = chessPausedSessionId ?: chessSessionId.takeIf { chessLiveWhenWallMs != null },
                title = if (chessPausedSessionId != null) "Chess session paused" else "Chess session active",
                body = if (chessPausedSessionId != null) "Your session is paused" else "Tap to return to your session",
                whenWallMs = chessLiveWhenWallMs,
                countDown = false,
                paused = chessPausedSessionId != null,
            ) && allOk
            allOk = reconcileLive(
                context = context,
                kind = LIVE_SKILL,
                expectedSessionId = skillPausedSessionId ?: skillSessionId.takeIf { skillLiveWhenWallMs != null },
                title = if (skillPausedSessionId != null) "Practice paused: ${skillName ?: "Skill"}" else "Practicing: ${skillName ?: "Skill"}",
                body = if (skillPausedSessionId != null) "Your session is paused" else "Active session timer",
                whenWallMs = skillLiveWhenWallMs,
                countDown = false,
                paused = skillPausedSessionId != null,
            ) && allOk
            return allOk
        }

        private fun reconcileScheduled(
            context: Context,
            kind: String,
            expectedSessionId: String?,
            delaySeconds: Int?,
            title: String,
            body: String,
        ): Boolean {
            val currentSessionId = getOwnerSessionId(context, kind)
            if (expectedSessionId == null) {
                return cancel(context, kind)
            }
            if (currentSessionId == expectedSessionId) {
                // A null delay means Flutter has no future trigger for this
                // reminder (for example, its check-in threshold was passed).
                // Remove any stale alarm still owned by this same session.
                if (delaySeconds == null) {
                    return cancel(context, kind, expectedSessionId)
                }
                val prefs = preferences(context)
                val storedTriggerWallMs = prefs.getLong(scheduledKey(kind, "trigger_wall_ms"), 0L)
                // No durable trigger timestamp means this one-shot reminder
                // was already delivered/expired; do not recreate it.
                if (storedTriggerWallMs <= 0L) return true
                val expectedTriggerWallMs = System.currentTimeMillis() +
                    (delaySeconds.coerceAtLeast(0).toLong() * 1000L)
                val storedTitle = prefs.getString(scheduledKey(kind, "title"), null)
                val storedBody = prefs.getString(scheduledKey(kind, "body"), null)
                val triggerDrifted =
                    kotlin.math.abs(storedTriggerWallMs - expectedTriggerWallMs) >
                        RECONCILE_TRIGGER_DRIFT_TOLERANCE_MS
                val contentChanged = storedTitle != title || storedBody != body
                if (!triggerDrifted && !contentChanged) {
                    return restoreScheduled(context, kind)
                }
                return schedule(
                    context = context,
                    kind = kind,
                    sessionId = expectedSessionId,
                    delaySeconds = delaySeconds.coerceAtLeast(0),
                    title = title,
                    body = body,
                )
            }
            val canceled = cancel(context, kind)
            if (!canceled) return false
            if (delaySeconds == null) return true
            return schedule(
                context = context,
                kind = kind,
                sessionId = expectedSessionId,
                delaySeconds = delaySeconds.coerceAtLeast(0),
                title = title,
                body = body,
            )
        }

        private fun reconcileLive(
            context: Context,
            kind: String,
            expectedSessionId: String?,
            title: String,
            body: String,
            whenWallMs: Long?,
            countDown: Boolean,
            paused: Boolean = false,
            resumeLabel: String = "Resume",
        ): Boolean {
            if (expectedSessionId == null || (!paused && whenWallMs == null)) {
                return cancelLive(context, kind)
            }
            val prefs = preferences(context)
            val currentSessionId = prefs.getString(liveKey(kind, "session_id"), null)
            val currentlyPaused = prefs.getBoolean(liveKey(kind, "paused"), false)
            val storedTitle = prefs.getString(liveKey(kind, "title"), null)
            val storedBody = prefs.getString(liveKey(kind, "body"), null)
            val storedCountDown = prefs.getBoolean(liveKey(kind, "count_down"), false)
            val storedWhenWallMs = prefs.getLong(liveKey(kind, "when_wall_ms"), 0L)
            val storedResumeLabel = prefs.getString(liveKey(kind, "resume_label"), "Resume")
                ?: "Resume"
            val stateMatches = currentSessionId == expectedSessionId &&
                currentlyPaused == paused &&
                storedTitle == title &&
                storedBody == body &&
                (if (paused) {
                    storedResumeLabel == resumeLabel
                } else {
                    val expectedWhen = whenWallMs ?: 0L
                    storedCountDown == countDown &&
                        kotlin.math.abs(storedWhenWallMs - expectedWhen) <=
                            RECONCILE_LIVE_DRIFT_TOLERANCE_MS
                })
            if (stateMatches) {
                return restoreLive(context, kind)
            }
            val canceled = cancelLive(context, kind)
            val updated = if (paused) {
                showPausedSession(
                    context = context,
                    kind = kind,
                    sessionId = expectedSessionId,
                    title = title,
                    body = body,
                    resumeLabel = resumeLabel,
                )
            } else {
                showLiveChronometer(
                    context = context,
                    kind = kind,
                    sessionId = expectedSessionId,
                    title = title,
                    body = body,
                    whenWallMs = whenWallMs ?: System.currentTimeMillis(),
                    countDown = countDown,
                )
            }
            return canceled && updated
        }

        /** Called only by a registered BOOT_COMPLETED / MY_PACKAGE_REPLACED receiver. */
        fun restoreAfterBoot(context: Context) {
            restoreScheduled(context, KIND_SPEND_TARGET)
            restoreScheduled(context, KIND_SPEND_CAP)
            restoreScheduled(context, KIND_CHESS_CHECK_IN)
            restoreScheduled(context, KIND_CHESS_CAP)
            restoreScheduled(context, KIND_SKILL_CAP)
            restoreScheduled(context, KIND_SPEND_TARGET_HEADS_UP)
            restoreScheduled(context, KIND_SPEND_CAP_HEADS_UP)
            restoreScheduled(context, KIND_CHESS_CAP_HEADS_UP)
            restoreScheduled(context, KIND_SKILL_CAP_HEADS_UP)
            restoreLive(context, LIVE_SPEND)
            restoreLive(context, LIVE_CHESS)
            restoreLive(context, LIVE_SKILL)
        }

        private fun headsUpTargetKind(kind: String): String? = when (kind) {
            KIND_SPEND_TARGET_HEADS_UP -> KIND_SPEND_TARGET
            KIND_SPEND_CAP_HEADS_UP -> KIND_SPEND_CAP
            KIND_CHESS_CAP_HEADS_UP -> KIND_CHESS_CAP
            KIND_SKILL_CAP_HEADS_UP -> KIND_SKILL_CAP
            else -> null
        }

        private fun headsUpLeadMs(kind: String): Long? = when (kind) {
            KIND_SPEND_TARGET_HEADS_UP -> SPEND_TARGET_HEADS_UP_LEAD_MS
            KIND_SPEND_CAP_HEADS_UP,
            KIND_CHESS_CAP_HEADS_UP,
            KIND_SKILL_CAP_HEADS_UP -> SESSION_CAP_HEADS_UP_LEAD_MS
            else -> null
        }

        private fun restoreScheduled(context: Context, kind: String): Boolean {
            if (!isFeatureEnabled(context, kind)) return true
            val spec = specFor(kind) ?: return false
            val prefs = preferences(context)
            val sessionId = prefs.getString(ownerKey(kind), null) ?: return true
            var triggerWallMs = prefs.getLong(scheduledKey(kind, "trigger_wall_ms"), 0L)
            if (triggerWallMs <= 0L) return true
            var triggerToken = getTriggerToken(context, kind)

            // Recompute a heads-up alarm from its actual target/cap alarm. If
            // the target is already inside the warning window (or has fired),
            // discard the stale early warning instead of delivering it late.
            val targetKind = headsUpTargetKind(kind)
            val leadMs = headsUpLeadMs(kind)
            if (targetKind != null && leadMs != null) {
                if (getOwnerSessionId(context, targetKind) != sessionId) {
                    return cancel(context, kind, sessionId)
                }
                val targetTriggerWallMs = prefs.getLong(
                    scheduledKey(targetKind, "trigger_wall_ms"),
                    0L,
                )
                val targetRemainingMs = targetTriggerWallMs - System.currentTimeMillis()
                if (targetTriggerWallMs <= 0L || targetRemainingMs <= leadMs) {
                    return cancel(context, kind, sessionId)
                }
                triggerWallMs = targetTriggerWallMs - leadMs
                val (newToken, nextSeq) = if (triggerToken.isNullOrBlank()) {
                    nextTriggerToken(context, kind)
                } else {
                    triggerToken to prefs.getLong(KEY_TOKEN_SEQ, 0L)
                }
                triggerToken = newToken
                val persisted = prefs.edit()
                    .putLong(scheduledKey(kind, "trigger_wall_ms"), triggerWallMs)
                    .putString(scheduledKey(kind, "trigger_token"), newToken)
                    .putLong(KEY_TOKEN_SEQ, nextSeq)
                    .commit()
                if (!persisted) return false
            } else if (triggerToken.isNullOrBlank()) {
                val (newToken, nextSeq) = nextTriggerToken(context, kind)
                triggerToken = newToken
                val persisted = prefs.edit()
                    .putString(scheduledKey(kind, "trigger_token"), newToken)
                    .putLong(KEY_TOKEN_SEQ, nextSeq)
                    .commit()
                if (!persisted) return false
            }

            val title = prefs.getString(scheduledKey(kind, "title"), null)
                ?: defaultTitleFor(kind)
            val body = prefs.getString(scheduledKey(kind, "body"), null)
                ?: defaultBodyFor(kind)
            return armScheduledAlarm(
                context = context,
                kind = kind,
                sessionId = sessionId,
                triggerWallMs = triggerWallMs,
                title = title,
                body = body,
                spec = spec,
                triggerToken = triggerToken,
            )
        }

        private fun restoreLive(context: Context, kind: String): Boolean {
            if (!isFeatureEnabled(context, kind)) return true
            val prefs = preferences(context)
            val sessionId = prefs.getString(liveKey(kind, "session_id"), null) ?: return true
            val title = prefs.getString(liveKey(kind, "title"), null) ?: return true
            val body = prefs.getString(liveKey(kind, "body"), null) ?: return true
            if (prefs.getBoolean(liveKey(kind, "paused"), false)) {
                return showPausedSession(
                    context = context,
                    kind = kind,
                    sessionId = sessionId,
                    title = title,
                    body = body,
                    resumeLabel = prefs.getString(liveKey(kind, "resume_label"), "Resume")
                        ?: "Resume",
                )
            }
            val whenWallMs = prefs.getLong(liveKey(kind, "when_wall_ms"), 0L)
            if (whenWallMs <= 0L) return true
            val countDown = prefs.getBoolean(liveKey(kind, "count_down"), false)
            return showLiveChronometer(
                context = context,
                kind = kind,
                sessionId = sessionId,
                title = title,
                body = body,
                whenWallMs = whenWallMs,
                countDown = countDown,
            )
        }
    }
}
