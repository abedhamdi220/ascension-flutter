package com.example.game

import android.app.AlarmManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Reschedules any pending Eye Break reminder alarm after a device reboot,
 * app update, or exact-alarm permission state change.
 */
class EyeBreakBootReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED -> {
                // Permission changes are NOT reboots and must never trigger
                // long-rest expiry logic that deletes an active due reminder.
                EyeBreakNotificationReceiver
                    .rescheduleAlarmForExactPermissionChange(context)
                return
            }

            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED -> Unit

            else -> return
        }

        val recoveryDue =
            EyeBreakNotificationReceiver.isRecoveryBreakDue(context)

        if (!recoveryDue &&
            !EyeBreakNotificationReceiver.isEnabled(context)
        ) {
            EyeBreakNotificationReceiver.clearScheduledTrigger(context)
            EyeBreakNotificationReceiver.clearAutomaticBreakDue(context)
            EyeBreakNotificationReceiver.cancelNotification(context)
            return
        }

        // The monotonic foreground timer cannot span a device reboot.
        // Use the persisted wall-clock due timestamp only to recognize
        // an automatic reminder that has been pending for the same
        // long-rest threshold used by ScreenTimeTracker.
        // Recovery breaks remain mandatory and survive.
        if (!recoveryDue &&
            EyeBreakNotificationReceiver.isAutomaticBreakDue(context)
        ) {
            val dueAt =
                EyeBreakNotificationReceiver
                    .getAutomaticBreakDueCreatedAtMs(context)

            val now = System.currentTimeMillis()

            if (
                dueAt > 0L &&
                now >= dueAt &&
                now - dueAt >=
                EyeBreakNotificationReceiver.LONG_REST_RESET_THRESHOLD_MS
            ) {
                // Preserve the scheduled trigger and notification unless
                // the durable automatic-break state was cleared successfully.
                if (
                    EyeBreakNotificationReceiver.clearAutomaticBreakDue(context)
                ) {
                    EyeBreakNotificationReceiver.clearScheduledTrigger(context)
                    EyeBreakNotificationReceiver.cancelNotification(context)
                }
                return
            }
        }

        if (EyeBreakNotificationReceiver.isBreakDue(context)) {
            val shownOrPersisted =
                EyeBreakNotificationReceiver.showNotification(
                    context,
                    isRecovery = recoveryDue,
                )

            if (shownOrPersisted) {
                EyeBreakNotificationReceiver.clearScheduledTrigger(context)
            }

            return
        }

        val triggerWallMs =
            EyeBreakNotificationReceiver.getScheduledTriggerWallMs(context)

        if (triggerWallMs <= 0L) return

        val remainingMs = triggerWallMs - System.currentTimeMillis()

        if (remainingMs <= 0L) {
            val overdueByMs = -remainingMs

            if (
                overdueByMs >=
                EyeBreakNotificationReceiver.LONG_REST_RESET_THRESHOLD_MS
            ) {
                // The device was away long enough after the reminder became
                // due; treat that off-screen interval as the required rest.
                // Clear durable due state first, then consume the trigger.
                if (
                    EyeBreakNotificationReceiver.clearAutomaticBreakDue(context)
                ) {
                    EyeBreakNotificationReceiver.clearScheduledTrigger(context)
                    EyeBreakNotificationReceiver.cancelNotification(context)
                }

                return
            }

            val shownOrPersisted =
                EyeBreakNotificationReceiver.showNotification(context)

            if (shownOrPersisted) {
                EyeBreakNotificationReceiver.clearScheduledTrigger(context)
            }

            return
        }

        val remainingSeconds =
            ((remainingMs + 999L) / 1000L).toInt()

        EyeBreakNotificationReceiver.scheduleAlarm(
            context,
            remainingSeconds,
        )
    }
}