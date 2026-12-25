package com.example.game

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.test.core.app.ApplicationProvider
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class NotificationReceiversTest {
    private lateinit var context: Context

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        context.getSharedPreferences(
            EyeBreakNotificationReceiver.PREFS_NAME,
            Context.MODE_PRIVATE,
        ).edit().clear().commit()
        context.getSharedPreferences(
            "ascension_session_notification_state",
            Context.MODE_PRIVATE,
        ).edit().clear().commit()
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.cancelAll()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.deleteNotificationChannel(
                SessionNotificationReceiver.SPEND_COMPLETION_CHANNEL_ID,
            )
            manager.deleteNotificationChannel("ascension_spend_target")
        }
    }

    @After
    fun tearDown() {
        context.getSharedPreferences(
            EyeBreakNotificationReceiver.PREFS_NAME,
            Context.MODE_PRIVATE,
        ).edit().clear().commit()
        context.getSharedPreferences(
            "ascension_session_notification_state",
            Context.MODE_PRIVATE,
        ).edit().clear().commit()
        (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
            .cancelAll()
    }

    @Test
    fun sessionNotificationActionsUseOpaqueIntentActionsNotDeepLinkUris() {
        val firstPayload = "spend_session|session-1|!action=resume"
        val secondPayload = "spend_session|session-2|!action=resume"

        val first = SessionNotificationReceiver.createSessionActionIntent(
            context,
            firstPayload,
        )
        val second = SessionNotificationReceiver.createSessionActionIntent(
            context,
            secondPayload,
        )

        assertNull(first.data)
        assertNull(second.data)
        assertNotNull(first.action)
        assertNotEquals(first.action, second.action)
        assertEquals(
            firstPayload,
            first.getStringExtra(EyeBreakNotificationReceiver.EXTRA_NOTIFICATION_PAYLOAD),
        )
        assertEquals(
            secondPayload,
            second.getStringExtra(EyeBreakNotificationReceiver.EXTRA_NOTIFICATION_PAYLOAD),
        )
    }

    @Test
    fun legacySessionNotificationDeepLinkIsStrippedWithoutDroppingPayload() {
        val payload = "spend_session|legacy-session|!action=resume"
        val legacyUri = Uri.parse(
            "ascension://session-notification/${Uri.encode(payload)}",
        )
        val legacyIntent = Intent(context, MainActivity::class.java).apply {
            data = legacyUri
            putExtra(EyeBreakNotificationReceiver.EXTRA_NOTIFICATION_PAYLOAD, payload)
        }

        val sanitized = sanitizeSessionNotificationIntent(legacyIntent)

        assertNull(sanitized.data)
        assertEquals(
            payload,
            sanitized.getStringExtra(EyeBreakNotificationReceiver.EXTRA_NOTIFICATION_PAYLOAD),
        )
        // Sanitizing works on a copy so callers holding the original Intent are
        // not unexpectedly mutated.
        assertEquals(legacyUri, legacyIntent.data)

        val unrelatedUri = Uri.parse("https://example.invalid/path")
        val unrelatedIntent = Intent(context, MainActivity::class.java).apply {
            data = unrelatedUri
        }
        assertEquals(unrelatedUri, sanitizeSessionNotificationIntent(unrelatedIntent).data)
    }

    @Test
    fun staleEyeBreakBroadcastDoesNotClearNewerGeneration() {
        val prefs = context.getSharedPreferences(
            EyeBreakNotificationReceiver.PREFS_NAME,
            Context.MODE_PRIVATE,
        )
        assertTrue(
            prefs.edit()
                .putString(EyeBreakNotificationReceiver.KEY_SCHEDULED_TRIGGER_TOKEN, "new-token")
                .putLong(EyeBreakNotificationReceiver.KEY_SCHEDULED_TRIGGER_WALL_MS, 123456789L)
                .commit(),
        )

        val staleIntent = Intent(context, EyeBreakNotificationReceiver::class.java)
            .putExtra(EyeBreakNotificationReceiver.EXTRA_TRIGGER_TOKEN, "old-token")
        EyeBreakNotificationReceiver().onReceive(context, staleIntent)

        assertEquals(
            "new-token",
            EyeBreakNotificationReceiver.getScheduledTriggerToken(context),
        )
        assertEquals(
            123456789L,
            EyeBreakNotificationReceiver.getScheduledTriggerWallMs(context),
        )
        assertFalse(EyeBreakNotificationReceiver.isAutomaticBreakDue(context))
    }

    @Test
    fun exactAlarmPermissionChangeDoesNotExpireLongPendingEyeBreak() {
        val createdAt = System.currentTimeMillis() - 5 * 60 * 1000L
        val prefs = context.getSharedPreferences(
            EyeBreakNotificationReceiver.PREFS_NAME,
            Context.MODE_PRIVATE,
        )
        assertTrue(
            prefs.edit()
                .putBoolean(EyeBreakNotificationReceiver.KEY_ENABLED, true)
                .putBoolean(EyeBreakNotificationReceiver.KEY_BREAK_DUE, true)
                .putLong(EyeBreakNotificationReceiver.KEY_BREAK_DUE_CREATED_AT_MS, createdAt)
                .commit(),
        )

        val permissionChanged = Intent(
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED,
        )
        EyeBreakBootReceiver().onReceive(context, permissionChanged)

        assertTrue(EyeBreakNotificationReceiver.isAutomaticBreakDue(context))
        assertEquals(
            createdAt,
            EyeBreakNotificationReceiver.getAutomaticBreakDueCreatedAtMs(context),
        )
    }


    @Test
    fun validEyeBreakBroadcastPersistsDueMarkerBeforeConsumingToken() {
        val prefs = context.getSharedPreferences(
            EyeBreakNotificationReceiver.PREFS_NAME,
            Context.MODE_PRIVATE,
        )
        assertTrue(
            prefs.edit()
                .putBoolean(EyeBreakNotificationReceiver.KEY_ENABLED, true)
                .putLong(
                    EyeBreakNotificationReceiver.KEY_SCHEDULED_TRIGGER_WALL_MS,
                    System.currentTimeMillis() - 1_000L,
                )
                .putString(EyeBreakNotificationReceiver.KEY_SCHEDULED_TRIGGER_TOKEN, "current-token")
                .commit(),
        )

        val currentIntent = Intent(context, EyeBreakNotificationReceiver::class.java)
            .putExtra(EyeBreakNotificationReceiver.EXTRA_TRIGGER_TOKEN, "current-token")
        EyeBreakNotificationReceiver().onReceive(context, currentIntent)

        assertTrue(EyeBreakNotificationReceiver.isAutomaticBreakDue(context))
        assertEquals(null, EyeBreakNotificationReceiver.getScheduledTriggerToken(context))
    }

    @Test
    fun disablingAutomaticRemindersDoesNotDeleteRecoveryBreak() {
        assertTrue(
            EyeBreakNotificationReceiver.markRecoveryBreakDue(
                context,
                sessionId = "skill-session-1",
                kind = "skill",
            ),
        )
        assertTrue(EyeBreakNotificationReceiver.setEnabled(context, false))

        assertTrue(EyeBreakNotificationReceiver.isRecoveryBreakDue(context))
        assertEquals(
            "skill-session-1",
            EyeBreakNotificationReceiver.getRecoverySessionId(context),
        )
        assertFalse(EyeBreakNotificationReceiver.isAutomaticBreakDue(context))
    }

    @Test
    fun permissionChangeDeliversExpiredTriggerWithoutDroppingDueMarker() {
        val prefs = context.getSharedPreferences(
            EyeBreakNotificationReceiver.PREFS_NAME,
            Context.MODE_PRIVATE,
        )
        assertTrue(
            prefs.edit()
                .putBoolean(EyeBreakNotificationReceiver.KEY_ENABLED, true)
                .putLong(
                    EyeBreakNotificationReceiver.KEY_SCHEDULED_TRIGGER_WALL_MS,
                    System.currentTimeMillis() - 1_000L,
                )
                .putString(EyeBreakNotificationReceiver.KEY_SCHEDULED_TRIGGER_TOKEN, "expired-token")
                .commit(),
        )

        val permissionChanged = Intent(
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED,
        )
        EyeBreakBootReceiver().onReceive(context, permissionChanged)

        assertTrue(EyeBreakNotificationReceiver.isAutomaticBreakDue(context))
        assertEquals(null, EyeBreakNotificationReceiver.getScheduledTriggerToken(context))
    }

    @Test
    fun bootLongRestThresholdKeepsReminderBeforeTwoMinutesAndExpiresAtOrAfter() {
        val prefs = context.getSharedPreferences(
            EyeBreakNotificationReceiver.PREFS_NAME,
            Context.MODE_PRIVATE,
        )

        for (overdueSeconds in listOf(119L, 120L, 121L)) {
            prefs.edit().clear().commit()
            assertTrue(
                prefs.edit()
                    .putBoolean(EyeBreakNotificationReceiver.KEY_ENABLED, true)
                    .putLong(
                        EyeBreakNotificationReceiver.KEY_SCHEDULED_TRIGGER_WALL_MS,
                        System.currentTimeMillis() - overdueSeconds * 1_000L,
                    )
                    .putString(
                        EyeBreakNotificationReceiver.KEY_SCHEDULED_TRIGGER_TOKEN,
                        "boot-token-$overdueSeconds",
                    )
                    .commit(),
            )

            EyeBreakBootReceiver().onReceive(
                context,
                Intent(Intent.ACTION_BOOT_COMPLETED),
            )

            assertEquals(
                overdueSeconds < 120L,
                EyeBreakNotificationReceiver.isAutomaticBreakDue(context),
            )
            assertEquals(
                null,
                EyeBreakNotificationReceiver.getScheduledTriggerToken(context),
            )
        }
    }

    @Test
    fun rebootNeverExpiresAnOutstandingRecoveryBreak() {
        assertTrue(
            EyeBreakNotificationReceiver.markRecoveryBreakDue(
                context,
                sessionId = "recovery-session",
                kind = "skill",
            ),
        )
        val prefs = context.getSharedPreferences(
            EyeBreakNotificationReceiver.PREFS_NAME,
            Context.MODE_PRIVATE,
        )
        assertTrue(
            prefs.edit()
                .putLong(
                    EyeBreakNotificationReceiver.KEY_SCHEDULED_TRIGGER_WALL_MS,
                    System.currentTimeMillis() - 10 * 60 * 1_000L,
                )
                .putString(
                    EyeBreakNotificationReceiver.KEY_SCHEDULED_TRIGGER_TOKEN,
                    "recovery-token",
                )
                .commit(),
        )

        EyeBreakBootReceiver().onReceive(
            context,
            Intent(Intent.ACTION_BOOT_COMPLETED),
        )

        assertTrue(EyeBreakNotificationReceiver.isRecoveryBreakDue(context))
        assertEquals(
            "recovery-session",
            EyeBreakNotificationReceiver.getRecoverySessionId(context),
        )
        assertFalse(EyeBreakNotificationReceiver.isAutomaticBreakDue(context))
    }

    @Test
    fun staleSessionBroadcastForSameSessionIdDoesNotConsumeNewGeneration() {
        val prefs = context.getSharedPreferences(
            "ascension_session_notification_state",
            Context.MODE_PRIVATE,
        )
        assertTrue(
            prefs.edit()
                .putString("owner.${SessionNotificationReceiver.KIND_CHESS_CAP}", "chess-1")
                .putString("schedule.${SessionNotificationReceiver.KIND_CHESS_CAP}.trigger_token", "new-token")
                .commit(),
        )

        val staleIntent = Intent(context, SessionNotificationReceiver::class.java)
            .putExtra(SessionNotificationReceiver.EXTRA_KIND, SessionNotificationReceiver.KIND_CHESS_CAP)
            .putExtra(SessionNotificationReceiver.EXTRA_SESSION_ID, "chess-1")
            .putExtra(SessionNotificationReceiver.EXTRA_TRIGGER_TOKEN, "old-token")
        SessionNotificationReceiver().onReceive(context, staleIntent)

        assertEquals(
            "chess-1",
            SessionNotificationReceiver.getOwnerSessionId(
                context,
                SessionNotificationReceiver.KIND_CHESS_CAP,
            ),
        )
        assertEquals(
            "new-token",
            SessionNotificationReceiver.getTriggerToken(
                context,
                SessionNotificationReceiver.KIND_CHESS_CAP,
            ),
        )
    }


    @Test
    fun disablingSessionFeatureHidesDeliveryButPreservesDurableSchedule() {
        assertTrue(
            SessionNotificationReceiver.schedule(
                context = context,
                kind = SessionNotificationReceiver.KIND_CHESS_CAP,
                sessionId = "chess-current",
                delaySeconds = 600,
            ),
        )
        val tokenBefore = SessionNotificationReceiver.getTriggerToken(
            context,
            SessionNotificationReceiver.KIND_CHESS_CAP,
        )
        assertNotNull(tokenBefore)

        assertTrue(
            SessionNotificationReceiver.setFeatureEnabled(
                context = context,
                feature = "chess",
                enabled = false,
                restore = false,
            ),
        )

        assertEquals(
            "chess-current",
            SessionNotificationReceiver.getOwnerSessionId(
                context,
                SessionNotificationReceiver.KIND_CHESS_CAP,
            ),
        )
        assertEquals(
            tokenBefore,
            SessionNotificationReceiver.getTriggerToken(
                context,
                SessionNotificationReceiver.KIND_CHESS_CAP,
            ),
        )
    }

    @Test
    fun reconciliationReplacesSameSessionAlarmWhenDeadlineChanges() {
        assertTrue(
            SessionNotificationReceiver.schedule(
                context = context,
                kind = SessionNotificationReceiver.KIND_CHESS_CAP,
                sessionId = "chess-current",
                delaySeconds = 300,
            ),
        )
        val oldToken = SessionNotificationReceiver.getTriggerToken(
            context,
            SessionNotificationReceiver.KIND_CHESS_CAP,
        )
        assertNotNull(oldToken)

        assertTrue(
            reconcileSessions(
                chessSessionId = "chess-current",
                chessCapDelaySeconds = 900,
                chessLiveWhenWallMs = System.currentTimeMillis(),
            ),
        )

        val updatedToken = SessionNotificationReceiver.getTriggerToken(
            context,
            SessionNotificationReceiver.KIND_CHESS_CAP,
        )
        assertNotNull(updatedToken)
        assertTrue(oldToken != updatedToken)
        val savedWallMs = context.getSharedPreferences(
            "ascension_session_notification_state",
            Context.MODE_PRIVATE,
        ).getLong("schedule.${SessionNotificationReceiver.KIND_CHESS_CAP}.trigger_wall_ms", 0L)
        assertTrue(savedWallMs - System.currentTimeMillis() >= 890_000L)
    }

    @Test
    fun liveReconciliationUpdatesTitleBodyCountDownAndStartForSameSession() {
        assertTrue(
            SessionNotificationReceiver.showLiveChronometer(
                context = context,
                kind = SessionNotificationReceiver.LIVE_CHESS,
                sessionId = "chess-live",
                title = "Old title",
                body = "Old body",
                whenWallMs = System.currentTimeMillis() - 5_000L,
                countDown = true,
            ),
        )
        val expectedStart = System.currentTimeMillis() - 20_000L

        assertTrue(
            reconcileSessions(
                chessSessionId = "chess-live",
                chessLiveWhenWallMs = expectedStart,
            ),
        )

        val prefs = context.getSharedPreferences(
            "ascension_session_notification_state",
            Context.MODE_PRIVATE,
        )
        assertEquals(
            "Chess session active",
            prefs.getString("live.${SessionNotificationReceiver.LIVE_CHESS}.title", null),
        )
        assertEquals(
            "Tap to return to your session",
            prefs.getString("live.${SessionNotificationReceiver.LIVE_CHESS}.body", null),
        )
        assertEquals(
            expectedStart,
            prefs.getLong("live.${SessionNotificationReceiver.LIVE_CHESS}.when_wall_ms", 0L),
        )
        assertFalse(
            prefs.getBoolean("live.${SessionNotificationReceiver.LIVE_CHESS}.count_down", true),
        )
        assertFalse(
            prefs.getBoolean("live.${SessionNotificationReceiver.LIVE_CHESS}.paused", true),
        )
    }

    @Test
    fun pausedLiveReconciliationUpdatesResumeLabelAndSessionText() {
        assertTrue(
            SessionNotificationReceiver.showPausedSession(
                context = context,
                kind = SessionNotificationReceiver.LIVE_CHESS,
                sessionId = "chess-paused",
                title = "Old paused title",
                body = "Old paused body",
                resumeLabel = "Continue old",
            ),
        )

        assertTrue(
            reconcileSessions(chessPausedSessionId = "chess-paused"),
        )

        val prefs = context.getSharedPreferences(
            "ascension_session_notification_state",
            Context.MODE_PRIVATE,
        )
        assertEquals(
            "Chess session paused",
            prefs.getString("live.${SessionNotificationReceiver.LIVE_CHESS}.title", null),
        )
        assertEquals(
            "Your session is paused",
            prefs.getString("live.${SessionNotificationReceiver.LIVE_CHESS}.body", null),
        )
        assertEquals(
            "Resume",
            prefs.getString("live.${SessionNotificationReceiver.LIVE_CHESS}.resume_label", null),
        )
        assertTrue(
            prefs.getBoolean("live.${SessionNotificationReceiver.LIVE_CHESS}.paused", false),
        )
    }

    @Test
    fun reconciliationCancelsAnExistingSameOwnerCheckInWhenDelayBecomesNull() {
        assertTrue(
            SessionNotificationReceiver.schedule(
                context = context,
                kind = SessionNotificationReceiver.KIND_CHESS_CHECK_IN,
                sessionId = "chess-current",
                delaySeconds = 300,
            ),
        )
        assertNotNull(
            SessionNotificationReceiver.getTriggerToken(
                context,
                SessionNotificationReceiver.KIND_CHESS_CHECK_IN,
            ),
        )

        assertTrue(
            reconcileSessions(
                chessSessionId = "chess-current",
                chessCheckInDelaySeconds = null,
                chessCapDelaySeconds = 3_000,
                chessLiveWhenWallMs = System.currentTimeMillis(),
            ),
        )
        assertEquals(
            null,
            SessionNotificationReceiver.getOwnerSessionId(
                context,
                SessionNotificationReceiver.KIND_CHESS_CHECK_IN,
            ),
        )
        assertNull(
            SessionNotificationReceiver.getTriggerToken(
                context,
                SessionNotificationReceiver.KIND_CHESS_CHECK_IN,
            ),
        )
    }

    private fun reconcileSessions(
        chessSessionId: String? = null,
        chessPausedSessionId: String? = null,
        chessCheckInDelaySeconds: Int? = null,
        chessCapDelaySeconds: Int? = null,
        chessLiveWhenWallMs: Long? = null,
    ): Boolean = SessionNotificationReceiver.reconcileActiveSessions(
        context = context,
        spendSessionId = null,
        spendTargetSessionId = null,
        spendTargetDelaySeconds = null,
        spendTargetHeadsUpDelaySeconds = null,
        spendItemName = null,
        spendCapDelaySeconds = null,
        spendCapHeadsUpDelaySeconds = null,
        spendLiveWhenWallMs = null,
        spendLiveCountDown = false,
        spendPausedSessionId = null,
        spendResumeAsContinue = false,
        chessSessionId = chessSessionId,
        chessPausedSessionId = chessPausedSessionId,
        chessCheckInDelaySeconds = chessCheckInDelaySeconds,
        chessCapDelaySeconds = chessCapDelaySeconds,
        chessCapHeadsUpDelaySeconds = null,
        chessLiveWhenWallMs = chessLiveWhenWallMs,
        skillSessionId = null,
        skillPausedSessionId = null,
        skillCapDelaySeconds = null,
        skillCapHeadsUpDelaySeconds = null,
        skillName = null,
        skillLiveWhenWallMs = null,
    )

    @Test
    fun spendCompletionChannelVibratesWithoutVibratingEarlyReminders() {
        assertTrue(
            SessionNotificationReceiver.schedule(
                context = context,
                kind = SessionNotificationReceiver.KIND_SPEND_TARGET,
                sessionId = "spend-target-alert",
                delaySeconds = 600,
            ),
        )
        assertTrue(
            SessionNotificationReceiver.schedule(
                context = context,
                kind = SessionNotificationReceiver.KIND_SPEND_TARGET_HEADS_UP,
                sessionId = "spend-target-alert",
                delaySeconds = 300,
            ),
        )
        assertTrue(
            SessionNotificationReceiver.schedule(
                context = context,
                kind = SessionNotificationReceiver.KIND_SPEND_CAP,
                sessionId = "spend-target-alert",
                delaySeconds = 14_400,
            ),
        )

        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val completionChannel = manager.getNotificationChannel(
            SessionNotificationReceiver.SPEND_COMPLETION_CHANNEL_ID,
        )
        assertNotNull(completionChannel)
        assertEquals(NotificationManager.IMPORTANCE_HIGH, completionChannel!!.importance)
        assertTrue(completionChannel.shouldVibrate())
        assertArrayEquals(longArrayOf(0L, 240L, 140L, 240L), completionChannel.vibrationPattern)

        // Five-minute warnings stay on the legacy, non-vibrating channel so
        // they do not vibrate before the actual session completion.
        val earlyReminderChannel = manager.getNotificationChannel("ascension_spend_target")
        assertNotNull(earlyReminderChannel)
        assertFalse(earlyReminderChannel!!.shouldVibrate())
    }

    @Test
    fun spendTargetCompletionNotificationIsIdempotentForTheSameSession() {
        assertTrue(
            SessionNotificationReceiver.notifySpendTargetReached(
                context = context,
                sessionId = "spend-target-once",
                itemName = "Reading",
            ),
        )

        val prefs = context.getSharedPreferences(
            "ascension_session_notification_state",
            Context.MODE_PRIVATE,
        )
        assertEquals(
            "spend-target-once",
            prefs.getString("delivered.spend_target.session_id", null),
        )
        val tokenSequenceAfterFirstDelivery = prefs.getLong("schedule_token_seq", 0L)
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val posted = manager.activeNotifications.single { it.id == 4301 }.notification
        assertEquals(SessionNotificationReceiver.SPEND_COMPLETION_CHANNEL_ID, posted.channelId)
        assertEquals(Notification.CATEGORY_ALARM, posted.category)
        assertEquals(2, posted.actions.size)

        // The local timer callback can race the already-fired AlarmManager
        // receiver. The second request must be a no-op, not a second alert.
        assertTrue(
            SessionNotificationReceiver.notifySpendTargetReached(
                context = context,
                sessionId = "spend-target-once",
                itemName = "Reading",
            ),
        )
        assertEquals(
            tokenSequenceAfterFirstDelivery,
            prefs.getLong("schedule_token_seq", 0L),
        )
        assertEquals(
            1,
            manager.activeNotifications.count { it.id == 4301 },
        )
    }

    @Test
    fun spendCompletionRemainsPendingWhileFeatureNotificationsAreDisabled() {
        assertTrue(
            SessionNotificationReceiver.setFeatureEnabled(
                context = context,
                feature = "spend",
                enabled = false,
                restore = false,
            ),
        )
        assertTrue(
            SessionNotificationReceiver.schedule(
                context = context,
                kind = SessionNotificationReceiver.KIND_SPEND_TARGET,
                sessionId = "spend-disabled-alert",
                delaySeconds = 0,
                title = "Spend target reached",
                body = "Reading reached its target.",
            ),
        )

        val prefs = context.getSharedPreferences(
            "ascension_session_notification_state",
            Context.MODE_PRIVATE,
        )
        assertEquals(
            "spend-disabled-alert",
            prefs.getString("owner.${SessionNotificationReceiver.KIND_SPEND_TARGET}", null),
        )
        assertTrue(
            prefs.getLong(
                "schedule.${SessionNotificationReceiver.KIND_SPEND_TARGET}.trigger_wall_ms",
                0L,
            ) > 0L,
        )
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        assertFalse(manager.activeNotifications.any { it.id == 4301 })

        assertTrue(
            SessionNotificationReceiver.setFeatureEnabled(
                context = context,
                feature = "spend",
                enabled = true,
                restore = true,
            ),
        )
        assertTrue(manager.activeNotifications.any { it.id == 4301 })
        assertEquals(
            "spend-disabled-alert",
            prefs.getString("delivered.spend_target.session_id", null),
        )
    }

    @Test
    fun spendHardCapUsesTheSameVibratingCompletionChannel() {
        assertTrue(
            SessionNotificationReceiver.schedule(
                context = context,
                kind = SessionNotificationReceiver.KIND_SPEND_CAP,
                sessionId = "spend-hard-cap",
                delaySeconds = 0,
                title = "Spend session limit reached",
                body = "The four-hour limit was reached.",
            ),
        )

        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val posted = manager.activeNotifications.single { it.id == 4303 }.notification
        assertEquals(SessionNotificationReceiver.SPEND_COMPLETION_CHANNEL_ID, posted.channelId)
        assertEquals(Notification.CATEGORY_ALARM, posted.category)
        assertEquals(1, posted.actions.size)
        assertEquals(
            "spend-hard-cap",
            context.getSharedPreferences(
                "ascension_session_notification_state",
                Context.MODE_PRIVATE,
            ).getString("delivered.spend_cap.session_id", null),
        )
    }

    @Test
    fun cancelForDifferentOwnerIsSuccessfulNoOp() {
        val prefs = context.getSharedPreferences(
            "ascension_session_notification_state",
            Context.MODE_PRIVATE,
        )
        assertTrue(
            prefs.edit()
                .putString("owner.${SessionNotificationReceiver.KIND_CHESS_CAP}", "chess-current")
                .putString("schedule.${SessionNotificationReceiver.KIND_CHESS_CAP}.trigger_token", "current-token")
                .commit(),
        )

        val canceled = SessionNotificationReceiver.cancel(
            context,
            SessionNotificationReceiver.KIND_CHESS_CAP,
            "chess-stale",
        )

        assertTrue(canceled)
        assertEquals(
            "chess-current",
            SessionNotificationReceiver.getOwnerSessionId(
                context,
                SessionNotificationReceiver.KIND_CHESS_CAP,
            ),
        )
        assertEquals(
            "current-token",
            SessionNotificationReceiver.getTriggerToken(
                context,
                SessionNotificationReceiver.KIND_CHESS_CAP,
            ),
        )
    }
}
