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
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return
        if (!EyeBreakNotificationReceiver.isEnabled(context)) {
            EyeBreakNotificationReceiver.clearScheduledTrigger(context)
            return
        }
        if (EyeBreakNotificationReceiver.isBreakDue(context)) {
            EyeBreakNotificationReceiver.clearScheduledTrigger(context)
            EyeBreakNotificationReceiver.showNotification(context)
            return
        }
        val triggerWallMs = EyeBreakNotificationReceiver.getScheduledTriggerWallMs(context)
        if (triggerWallMs <= 0L) return

        val remainingMs = triggerWallMs - System.currentTimeMillis()
        if (remainingMs <= 0L) {
            EyeBreakNotificationReceiver.clearScheduledTrigger(context)
            EyeBreakNotificationReceiver.showNotification(context)
            return
        }
        val remainingSeconds = ((remainingMs + 999L) / 1000L).toInt()
        EyeBreakNotificationReceiver.scheduleAlarm(context, remainingSeconds)
    }
}
