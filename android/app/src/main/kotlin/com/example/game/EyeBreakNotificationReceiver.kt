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

class EyeBreakNotificationReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        clearScheduledTrigger(context)
        showNotification(context)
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
        const val KEY_ENABLED = "eye_break_enabled"
        const val LONG_REST_RESET_THRESHOLD_MS = 2 * 60 * 1000L

        const val EXTRA_NOTIFICATION_PAYLOAD = "notification_payload"
        const val PAYLOAD_EYE_BREAK = "eye_break"

        fun setEnabled(context: Context, enabled: Boolean) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_ENABLED, enabled)
                .apply()
            if (!enabled) {
                cancelAlarm(context)
                // Keep a pending notification if it belongs to a recovery obligation.
                if (!isRecoveryBreakDue(context)) {
                    cancelNotification(context)
                }
                // Disabling future reminders must not erase a break that is
                // required to recover a session already paused for Eye Break.
                clearAutomaticBreakDue(context)
            }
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

        fun setScheduledTriggerWallMs(context: Context, wallMs: Long) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putLong(KEY_SCHEDULED_TRIGGER_WALL_MS, wallMs)
                .apply()
        }

        fun clearScheduledTrigger(context: Context) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .remove(KEY_SCHEDULED_TRIGGER_WALL_MS)
                .apply()
        }

        fun pendingIntent(context: Context): PendingIntent {
            val intent = Intent(context, EyeBreakNotificationReceiver::class.java)
            return PendingIntent.getBroadcast(
                context,
                REQUEST_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        fun scheduleAlarm(context: Context, delaySeconds: Int) {
            cancelAlarm(context)
            if (delaySeconds <= 0) {
                showNotification(context)
                return
            }
            ensureChannel(context)
            val delayMs = delaySeconds * 1000L
            setScheduledTriggerWallMs(context, System.currentTimeMillis() + delayMs)
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val pending = pendingIntent(context)
            val triggerAt = SystemClock.elapsedRealtime() + delayMs
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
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
        }

        fun cancelAlarm(context: Context) {
            clearScheduledTrigger(context)
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.cancel(pendingIntent(context))
        }

        fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as NotificationManager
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
        ) {
            // Recovery breaks must remain visible even if future automatic
            // reminders are turned off in Settings.
            if (!isRecovery && !isEnabled(context)) return
            if (!isRecovery && !setBreakDue(context, true)) return
            ensureChannel(context)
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
                .setAutoCancel(true)
                .setContentIntent(pendingOpen)
                .build()

            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as NotificationManager
            manager.notify(NOTIFICATION_ID, notification)
        }

        fun cancelNotification(context: Context) {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as NotificationManager
            manager.cancel(NOTIFICATION_ID)
        }
    }
}
