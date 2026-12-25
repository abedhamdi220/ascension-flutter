package com.example.game

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class NotificationTapQueueStoreTest {
    private lateinit var context: Context

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        context.getSharedPreferences(
            EyeBreakNotificationReceiver.PREFS_NAME,
            Context.MODE_PRIVATE,
        ).edit().clear().commit()
    }

    @After
    fun tearDown() {
        context.getSharedPreferences(
            EyeBreakNotificationReceiver.PREFS_NAME,
            Context.MODE_PRIVATE,
        ).edit().clear().commit()
    }

    @Test
    fun enqueuePeekAndAckAreDurableAndIdempotent() {
        val id = NotificationTapQueueStore.enqueue(
            context,
            "chess_session|chess-1|pause",
        ) ?: error("Expected notification tap to be persisted")
        assertEquals(
            listOf(mapOf("id" to id, "payload" to "chess_session|chess-1|pause")),
            NotificationTapQueueStore.peek(context),
        )

        assertTrue(NotificationTapQueueStore.acknowledge(context, id))
        assertTrue(NotificationTapQueueStore.peek(context).isEmpty())
        assertTrue(NotificationTapQueueStore.acknowledge(context, id))
    }

    @Test
    fun malformedQueueIsQuarantinedWithoutDestroyingOriginalBytes() {
        val prefs = context.getSharedPreferences(
            EyeBreakNotificationReceiver.PREFS_NAME,
            Context.MODE_PRIVATE,
        )
        val corrupt = "[{broken-json"
        assertTrue(prefs.edit().putString("pending_notification_taps", corrupt).commit())

        assertTrue(NotificationTapQueueStore.peek(context).isEmpty())
        assertEquals(
            corrupt,
            prefs.getString("pending_notification_taps_corrupt_backup", null),
        )
        assertEquals("[]", prefs.getString("pending_notification_taps", null))

        val newId = NotificationTapQueueStore.enqueue(context, "spend_session|spend-2|finish")
        assertNotNull(newId)
        assertEquals(1, NotificationTapQueueStore.peek(context).size)
    }

    @Test
    fun legacySingleTapMigratesOnlyAfterDurableCommit() {
        val prefs = context.getSharedPreferences(
            EyeBreakNotificationReceiver.PREFS_NAME,
            Context.MODE_PRIVATE,
        )
        assertTrue(
            prefs.edit()
                .putString("pending_notification_payload", "skill_session|skill-legacy")
                .commit(),
        )

        val migrated = NotificationTapQueueStore.peek(context)
        assertEquals(1, migrated.size)
        assertEquals("skill_session|skill-legacy", migrated.single()["payload"])
        assertNull(prefs.getString("pending_notification_payload", null))
        assertEquals(migrated.single()["id"], NotificationTapQueueStore.peek(context).single()["id"])
    }

    @Test
    fun queueHasBoundAndNeverDropsExistingUnacknowledgedEvents() {
        repeat(256) { index ->
            assertNotNull(
                "enqueue $index should fit in the bounded queue",
                NotificationTapQueueStore.enqueue(context, "session|$index|open"),
            )
        }
        assertNull(NotificationTapQueueStore.enqueue(context, "session|overflow|open"))
        assertEquals(256, NotificationTapQueueStore.peek(context).size)
    }

    @Test
    fun blankPayloadAndBlankAckAreRejected() {
        assertNull(NotificationTapQueueStore.enqueue(context, "  "))
        assertFalse(NotificationTapQueueStore.acknowledge(context, "  "))
    }
}
