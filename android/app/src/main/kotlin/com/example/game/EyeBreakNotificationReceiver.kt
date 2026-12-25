package com.example.game

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import java.util.concurrent.atomic.AtomicLong

class EyeBreakNotificationReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val incomingToken = intent.getStringExtra(EXTRA_TRIGGER_TOKEN)
        val storedToken = getScheduledTriggerToken(context)
        // Reject stale broadcasts that arrive after a cancel or reschedule.
        // Never clear the newer schedule's trigger timestamp or token.
        if (incomingToken.isNullOrBlank() || storedToken.isNullOrBlank() || incomingToken != storedToken) {
            return
        }
        // Persist the due obligation before consuming this one-shot trigger.
        // If persistence fails, keep the trigger metadata so boot/reconcile can
        // restore it instead of silently losing the reminder.
        if (!showNotification(context)) return
        clearScheduledTriggerIfMatching(context, incomingToken)
    }

    companion object {
        const val CHANNEL_ID = "ascension_eye_break"
        const val NOTIFICATION_ID = 4201
        const val REQUEST_CODE = 4202
        const val PREFS_NAME = "ascension_eye_break_prefs"
        const val KEY_BREAK_DUE = "break_due"
        const val KEY_BREAK_DUE_CREATED_AT_MS = "break_due_created_at_ms"
        const val KEY_RECOVERY_BREAK_DUE = "recovery_break_due"
        const val KEY_RECOVERY_SESSION_ID = "recovery_session_id"
        const val KEY_RECOVERY_KIND = "recovery_kind"
        const val KEY_RECOVERY_CREATED_AT_MS = "recovery_created_at_ms"
        const val KEY_SCHEDULED_TRIGGER_WALL_MS = "scheduled_trigger_wall_ms"
        const val KEY_SCHEDULED_TRIGGER_TOKEN = "scheduled_trigger_token"
        const val KEY_TRIGGER_TOKEN_SEQ = "scheduled_trigger_token_seq"
        const val KEY_ENABLED = "eye_break_enabled"
        const val LONG_REST_RESET_THRESHOLD_MS = 2 * 60 * 1000L

        const val EXTRA_NOTIFICATION_PAYLOAD = "notification_payload"
        const val EXTRA_TRIGGER_TOKEN = "eye_break_trigger_token"
        const val PAYLOAD_EYE_BREAK = "eye_break"

        private val processTokenSequence = AtomicLong(0L)

        private fun nextTriggerToken(context: Context): String {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val persistedSeq = prefs.getLong(KEY_TRIGGER_TOKEN_SEQ, 0L) + 1L
            val procSeq = processTokenSequence.incrementAndGet()
            return "${System.currentTimeMillis()}_${persistedSeq}_$procSeq"
        }

        fun setEnabled(context: Context, enabled: Boolean): Boolean {
            val saved = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_ENABLED, enabled)
                .commit()
            if (!saved) return false
            if (!enabled) {
                var allOk = true
                // Attempt every cleanup even if one operation fails. The
                // durable enabled=false flag prevents future automatic alarms;
                // a failed native cancellation is surfaced to Flutter for retry.
                allOk = cancelAlarm(context) && allOk
                if (!isRecoveryBreakDue(context)) {
                    allOk = cancelNotification(context) && allOk
                }
                // Disabling future reminders must not erase a break that is
                // required to recover a session already paused for Eye Break.
                allOk = clearAutomaticBreakDue(context) && allOk
                return allOk
            }
            return true
        }

        fun isEnabled(context: Context): Boolean =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(KEY_ENABLED, true)

        fun setBreakDue(context: Context, due: Boolean): Boolean {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val editor = prefs.edit().putBoolean(KEY_BREAK_DUE, due)
            if (due) {
                // Preserve the first due time so a device reboot cannot turn a
                // stale automatic reminder into a newly-created obligation.
                if (!prefs.getBoolean(KEY_BREAK_DUE, false) ||
                    prefs.getLong(KEY_BREAK_DUE_CREATED_AT_MS, 0L) <= 0L) {
                    editor.putLong(KEY_BREAK_DUE_CREATED_AT_MS, System.currentTimeMillis())
                }
            } else {
                editor.remove(KEY_BREAK_DUE_CREATED_AT_MS)
            }
            return editor.commit()
        }

        fun getAutomaticBreakDueCreatedAtMs(context: Context): Long =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getLong(KEY_BREAK_DUE_CREATED_AT_MS, 0L)

        fun markRecoveryBreakDue(
            context: Context,
            sessionId: String? = null,
            kind: String? = null,
        ): Boolean {
            val editor = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_RECOVERY_BREAK_DUE, true)
                .putLong(KEY_RECOVERY_CREATED_AT_MS, System.currentTimeMillis())
            if (!sessionId.isNullOrBlank()) {
                editor.putString(KEY_RECOVERY_SESSION_ID, sessionId.trim())
            } else {
                editor.remove(KEY_RECOVERY_SESSION_ID)
            }
            if (!kind.isNullOrBlank()) {
                editor.putString(KEY_RECOVERY_KIND, kind.trim())
            } else {
                editor.remove(KEY_RECOVERY_KIND)
            }
            return editor.commit()
        }

        fun getRecoverySessionId(context: Context): String? =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getString(KEY_RECOVERY_SESSION_ID, null)
                ?.takeIf { it.isNotBlank() }

        fun clearRecoveryBreakDue(
            context: Context,
            expectedSessionId: String? = null,
        ): Boolean {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            if (!expectedSessionId.isNullOrBlank()) {
                val stored = prefs.getString(KEY_RECOVERY_SESSION_ID, null)
                // Only skip clearing if the marker explicitly belongs to a
                // different session. Legacy boolean markers without a sessionId
                // are cleared so they cannot become permanently orphaned.
                if (!stored.isNullOrBlank() && stored != expectedSessionId.trim()) {
                    return false
                }
            }
            return prefs.edit()
                .putBoolean(KEY_RECOVERY_BREAK_DUE, false)
                .remove(KEY_RECOVERY_SESSION_ID)
                .remove(KEY_RECOVERY_KIND)
                .remove(KEY_RECOVERY_CREATED_AT_MS)
                .commit()
        }

        fun isAutomaticBreakDue(context: Context): Boolean =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(KEY_BREAK_DUE, false)

        fun isRecoveryBreakDue(context: Context): Boolean =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(KEY_RECOVERY_BREAK_DUE, false)

        fun isBreakDue(context: Context): Boolean =
            isAutomaticBreakDue(context) || isRecoveryBreakDue(context)

        fun clearAutomaticBreakDue(context: Context): Boolean =
            setBreakDue(context, false)

        fun clearBreakDue(context: Context): Boolean {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return prefs.edit()
                .putBoolean(KEY_BREAK_DUE, false)
                .putBoolean(KEY_RECOVERY_BREAK_DUE, false)
                .remove(KEY_BREAK_DUE_CREATED_AT_MS)
                .remove(KEY_RECOVERY_SESSION_ID)
                .remove(KEY_RECOVERY_KIND)
                .remove(KEY_RECOVERY_CREATED_AT_MS)
                .commit()
        }

        fun consumeBreakDue(context: Context): Boolean {
            val due = isBreakDue(context)
            if (!due) return false
            return clearBreakDue(context)
        }

        fun getScheduledTriggerWallMs(context: Context): Long =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getLong(KEY_SCHEDULED_TRIGGER_WALL_MS, 0L)

        fun getScheduledTriggerToken(context: Context): String? =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getString(KEY_SCHEDULED_TRIGGER_TOKEN, null)
                ?.takeIf { it.isNotBlank() }

        fun setScheduledTriggerWallMs(context: Context, wallMs: Long): Boolean =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putLong(KEY_SCHEDULED_TRIGGER_WALL_MS, wallMs)
                .commit()

        fun clearScheduledTrigger(context: Context): Boolean =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .remove(KEY_SCHEDULED_TRIGGER_WALL_MS)
                .remove(KEY_SCHEDULED_TRIGGER_TOKEN)
                .commit()

        private fun clearScheduledTriggerIfMatching(context: Context, token: String): Boolean {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val current = prefs.getString(KEY_SCHEDULED_TRIGGER_TOKEN, null)
            if (current.isNullOrBlank() || current != token) return false
            return prefs.edit()
                .remove(KEY_SCHEDULED_TRIGGER_WALL_MS)
                .remove(KEY_SCHEDULED_TRIGGER_TOKEN)
                .commit()
        }

        fun pendingIntent(context: Context, triggerToken: String = ""): PendingIntent {
            val intent = Intent(context, EyeBreakNotificationReceiver::class.java).apply {
                if (triggerToken.isNotBlank()) {
                    putExtra(EXTRA_TRIGGER_TOKEN, triggerToken)
                }
            }
            return PendingIntent.getBroadcast(
                context,
                REQUEST_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        fun scheduleAlarm(context: Context, delaySeconds: Int): Boolean {
            // Invalidate any prior generation token before scheduling anew.
            val canceled = cancelAlarm(context)
            if (!canceled) return false

            if (delaySeconds <= 0) {
                return showNotification(context)
            }
            ensureChannel(context)
            val delayMs = delaySeconds * 1000L
            val triggerWallMs = System.currentTimeMillis() + delayMs
            val token = nextTriggerToken(context)
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val nextSeq = prefs.getLong(KEY_TRIGGER_TOKEN_SEQ, 0L) + 1L
            // Persist the new trigger timestamp and token BEFORE arming AlarmManager
            // so a fast broadcast can always verify its own generation token.
            val persisted = prefs.edit()
                .putLong(KEY_SCHEDULED_TRIGGER_WALL_MS, triggerWallMs)
                .putString(KEY_SCHEDULED_TRIGGER_TOKEN, token)
                .putLong(KEY_TRIGGER_TOKEN_SEQ, nextSeq)
                .commit()
            if (!persisted) return false

            return armAlarm(context, delayMs, token)
        }

        /**
         * Re-arms an already-scheduled Eye Break alarm when the exact-alarm
         * permission state changes, without executing reboot long-rest expiry.
         */
        fun rescheduleAlarmForExactPermissionChange(context: Context): Boolean {
            val recoveryDue = isRecoveryBreakDue(context)
            if (!recoveryDue && !isEnabled(context)) {
                return true
            }
            if (isBreakDue(context)) {
                // A due marker is already durable. Re-display (or retain it
                // while permission is denied), then consume only this schedule.
                val shownOrPersisted = showNotification(context, isRecovery = recoveryDue)
                if (shownOrPersisted) clearScheduledTrigger(context)
                return shownOrPersisted
            }
            val triggerWallMs = getScheduledTriggerWallMs(context)
            val existingToken = getScheduledTriggerToken(context)
            if (triggerWallMs <= 0L) return true
            val remainingMs = triggerWallMs - System.currentTimeMillis()
            if (remainingMs <= 0L) {
                // Persist break_due before consuming the trigger token. If the
                // SharedPreferences commit fails, the token remains available
                // for boot/reconciliation to retry instead of losing the break.
                val shownOrPersisted = showNotification(context, isRecovery = recoveryDue)
                if (shownOrPersisted) clearScheduledTrigger(context)
                return shownOrPersisted
            }
            if (existingToken.isNullOrBlank()) {
                val remainingSeconds = ((remainingMs + 999L) / 1000L).toInt()
                return scheduleAlarm(context, remainingSeconds)
            }
            ensureChannel(context)
            return armAlarm(context, remainingMs, existingToken)
        }

        private fun armAlarm(context: Context, delayMs: Long, token: String): Boolean {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                ?: return false
            val pending = pendingIntent(context, token)
            val triggerAt = SystemClock.elapsedRealtime() + delayMs
            val canScheduleExact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                alarmManager.canScheduleExactAlarms()
            return try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    if (canScheduleExact) {
                        try {
                            alarmManager.setExactAndAllowWhileIdle(
                                AlarmManager.ELAPSED_REALTIME_WAKEUP,
                                triggerAt,
                                pending,
                            )
                            return true
                        } catch (_: SecurityException) {
                            // Access was revoked after the check; use inexact below.
                        }
                    }
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.ELAPSED_REALTIME_WAKEUP,
                        triggerAt,
                        pending,
                    )
                } else {
                    alarmManager.set(
                        AlarmManager.ELAPSED_REALTIME_WAKEUP,
                        triggerAt,
                        pending,
                    )
                }
                true
            } catch (_: Exception) {
                false
            }
        }

        fun cancelAlarm(context: Context): Boolean {
            // Invalidate persisted token first so an already-dispatched broadcast
            // becomes a guaranteed no-op even if AlarmManager cancellation races.
            val cleared = clearScheduledTrigger(context)
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                ?: return false
            return try {
                alarmManager.cancel(pendingIntent(context))
                cleared
            } catch (_: Exception) {
                false
            }
        }

        fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as? NotificationManager ?: return
            if (manager.getNotificationChannel(CHANNEL_ID) != null) return
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Eye Break Reminders",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Alerts you when it is time to rest your eyes."
            }
            manager.createNotificationChannel(channel)
        }

        fun showNotification(
            context: Context,
            isRecovery: Boolean = isRecoveryBreakDue(context),
        ): Boolean {
            // Recovery breaks must remain visible even if future automatic
            // reminders are turned off in Settings.
            if (!isRecovery && !isEnabled(context)) return true
            if (!isRecovery && !setBreakDue(context, true)) return false
            ensureChannel(context)
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as? NotificationManager ?: return false
            val channelAllowsNotifications =
                Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                    manager.getNotificationChannel(CHANNEL_ID)?.importance !=
                    NotificationManager.IMPORTANCE_NONE
            if (!NotificationManagerCompat.from(context).areNotificationsEnabled() ||
                !channelAllowsNotifications) {
                // Keep the persisted due marker. ScreenTimeTracker can retry
                // when the app returns after notification access is restored.
                return true
            }
            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(EXTRA_NOTIFICATION_PAYLOAD, PAYLOAD_EYE_BREAK)
            }
            val pendingOpen = PendingIntent.getActivity(
                context,
                NOTIFICATION_ID,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

            val notification = NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_eye_break_notification)
                .setContentTitle("Time for an eye break")
                .setContentText("Rest your eyes for 30 seconds before continuing.")
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setOnlyAlertOnce(true)
                .setAutoCancel(true)
                .setContentIntent(pendingOpen)
                .build()

            try {
                manager.notify(NOTIFICATION_ID, notification)
            } catch (_: SecurityException) {
                // The due marker remains persisted for a later retry.
            }
            return true
        }

        fun cancelNotification(context: Context): Boolean {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as? NotificationManager ?: return false
            return try {
                manager.cancel(NOTIFICATION_ID)
                true
            } catch (_: Exception) {
                false
            }
        }
    }
}
