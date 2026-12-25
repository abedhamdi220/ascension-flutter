package com.example.game

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class WidgetActionQueueStoreTest {
    private lateinit var context: Context

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        context.getSharedPreferences(
            AscensionFocusWidgetProvider.PREFS_NAME,
            Context.MODE_PRIVATE,
        ).edit().clear().commit()
    }

    @After
    fun tearDown() {
        context.getSharedPreferences(
            AscensionFocusWidgetProvider.PREFS_NAME,
            Context.MODE_PRIVATE,
        ).edit().clear().commit()
    }

    @Test
    fun enqueuePeekAndAckPreserveFifoAndAreIdempotent() {
        val first = WidgetActionQueueStore.enqueue(
            context,
            AscensionFocusWidgetProvider.ACTION_SPEND,
        ) ?: error("First widget action was not persisted")
        val second = WidgetActionQueueStore.enqueue(
            context,
            AscensionFocusWidgetProvider.ACTION_RECOVER,
        ) ?: error("Second widget action was not persisted")

        assertEquals(
            listOf(
                mapOf("id" to first, "action" to "spend"),
                mapOf("id" to second, "action" to "recover"),
            ),
            WidgetActionQueueStore.peek(context),
        )
        assertTrue(WidgetActionQueueStore.acknowledge(context, first))
        assertEquals(
            listOf(mapOf("id" to second, "action" to "recover")),
            WidgetActionQueueStore.peek(context),
        )
        assertTrue(WidgetActionQueueStore.acknowledge(context, first))
    }

    @Test
    fun invalidActionsAndBlankAcknowledgementsAreRejected() {
        assertNull(WidgetActionQueueStore.enqueue(context, "unknown"))
        assertFalse(WidgetActionQueueStore.acknowledge(context, "  "))
        assertTrue(WidgetActionQueueStore.peek(context).isEmpty())
    }

    @Test
    fun legacyDelimitedQueueMigratesToJsonWithoutChangingEntries() {
        val prefs = context.getSharedPreferences(
            AscensionFocusWidgetProvider.PREFS_NAME,
            Context.MODE_PRIVATE,
        )
        assertTrue(
            prefs.edit()
                .putString("pending_action_queue", "old-1:spend,old-2:recover")
                .commit(),
        )

        assertEquals(
            listOf(
                mapOf("id" to "old-1", "action" to "spend"),
                mapOf("id" to "old-2", "action" to "recover"),
            ),
            WidgetActionQueueStore.peek(context),
        )
        assertTrue(prefs.getString("pending_action_queue", "")!!.startsWith("["))
    }

    @Test
    fun malformedQueueIsQuarantinedBeforeNewActionsAreAccepted() {
        val prefs = context.getSharedPreferences(
            AscensionFocusWidgetProvider.PREFS_NAME,
            Context.MODE_PRIVATE,
        )
        val corrupt = "[{broken-json"
        assertTrue(prefs.edit().putString("pending_action_queue", corrupt).commit())

        assertTrue(WidgetActionQueueStore.peek(context).isEmpty())
        assertEquals(
            corrupt,
            prefs.getString("pending_action_queue_corrupt_backup", null),
        )
        assertNull(
            WidgetActionQueueStore.enqueue(
                context,
                AscensionFocusWidgetProvider.ACTION_SPEND,
            ),
        )
        assertTrue(
            WidgetActionQueueStore.enqueue(
                context,
                AscensionFocusWidgetProvider.ACTION_SPEND,
            ) != null,
        )
    }

    @Test
    fun queueRejectsOverflowRatherThanDroppingPendingActions() {
        repeat(256) {
            assertTrue(
                WidgetActionQueueStore.enqueue(
                    context,
                    AscensionFocusWidgetProvider.ACTION_SPEND,
                ) != null,
            )
        }
        assertNull(
            WidgetActionQueueStore.enqueue(
                context,
                AscensionFocusWidgetProvider.ACTION_RECOVER,
            ),
        )
        assertEquals(256, WidgetActionQueueStore.peek(context).size)
    }
    @Test
    fun concurrentEnqueuesRemainUniqueAndDurable() {
        val executor = Executors.newFixedThreadPool(8)
        try {
            val tasks = (0 until 64).map { index ->
                executor.submit<String?> {
                    WidgetActionQueueStore.enqueue(
                        context,
                        if (index % 2 == 0) {
                            AscensionFocusWidgetProvider.ACTION_SPEND
                        } else {
                            AscensionFocusWidgetProvider.ACTION_RECOVER
                        },
                    )
                }
            }
            val ids = tasks.map { task ->
                task.get(10, TimeUnit.SECONDS)
                    ?: error("Concurrent widget action was not persisted")
            }
            val persisted = WidgetActionQueueStore.peek(context)

            assertEquals(64, ids.toSet().size)
            assertEquals(64, persisted.size)
            assertEquals(ids.toSet(), persisted.map { it["id"] }.toSet())
            assertEquals(32, persisted.count { it["action"] == "spend" })
            assertEquals(32, persisted.count { it["action"] == "recover" })
        } finally {
            executor.shutdownNow()
        }
    }

}
