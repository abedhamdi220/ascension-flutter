package com.example.game

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Reschedules any pending Eye Break reminder alarm after a device reboot
 * (since Android clears AlarmManager schedules on restart).
 */
class EyeBreakBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED &&
            intent.action != Intent.ACTION_MY_PACKAGE_REPLACED) return

        val recoveryDue = EyeBreakNotificationReceiver.isRecoveryBreakDue(context)
        if (!recoveryDue && !EyeBreakNotificationReceiver.isEnabled(context)) {
            EyeBreakNotificationReceiver.clearScheduledTrigger(context)
            EyeBreakNotificationReceiver.clearAutomaticBreakDue(context)
            EyeBreakNotificationReceiver.cancelNotification(context)
            return
        }

        // The monotonic foreground timer cannot span a device reboot. Use the
        // persisted wall-clock due timestamp only to recognize an automatic
        // reminder that has been pending for the same long-rest threshold used
        // by ScreenTimeTracker. Recovery breaks remain mandatory and survive.
        if (!recoveryDue && EyeBreakNotificationReceiver.isAutomaticBreakDue(context)) {
            val dueAt = EyeBreakNotificationReceiver.getAutomaticBreakDueCreatedAtMs(context)
            val now = System.currentTimeMillis()
            if (dueAt > 0L && now >= dueAt &&
                now - dueAt >= EyeBreakNotificationReceiver.LONG_REST_RESET_THRESHOLD_MS) {
                EyeBreakNotificationReceiver.clearAutomaticBreakDue(context)
                EyeBreakNotificationReceiver.clearScheduledTrigger(context)
                EyeBreakNotificationReceiver.cancelNotification(context)
                return
            }
        }

        if (EyeBreakNotificationReceiver.isBreakDue(context)) {
            EyeBreakNotificationReceiver.clearScheduledTrigger(context)
            EyeBreakNotificationReceiver.showNotification(context, isRecovery = recoveryDue)
            return
        }

        val triggerWallMs = EyeBreakNotificationReceiver.getScheduledTriggerWallMs(context)
        if (triggerWallMs <= 0L) return

        val remainingMs = triggerWallMs - System.currentTimeMillis()
        if (remainingMs <= 0L) {
            EyeBreakNotificationReceiver.clearScheduledTrigger(context)
            val overdueByMs = -remainingMs
            if (overdueByMs >= EyeBreakNotificationReceiver.LONG_REST_RESET_THRESHOLD_MS) {
                // The device was away long enough after the reminder became
                // due; treat that off-screen interval as the required rest.
                EyeBreakNotificationReceiver.clearAutomaticBreakDue(context)
                EyeBreakNotificationReceiver.cancelNotification(context)
                return
            }
            EyeBreakNotificationReceiver.showNotification(context)
            return
        }
        val remainingSeconds = ((remainingMs + 999L) / 1000L).toInt()
        EyeBreakNotificationReceiver.scheduleAlarm(context, remainingSeconds)
    }
}
