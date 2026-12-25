package com.example.game

import android.content.Context
import android.content.SharedPreferences
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject

/**
 * Durable, bounded notification-action queue shared by MainActivity and its
 * native tests. Events are removed only by an explicit ACK from Flutter.
 */
internal object NotificationTapQueueStore {
    private const val TAG = "NotificationTapQueue"
    private const val PREFS_NAME = EyeBreakNotificationReceiver.PREFS_NAME
    private const val QUEUE_KEY = "pending_notification_taps"
    private const val LEGACY_KEY = "pending_notification_payload"
    private const val MAX_ITEMS = 256
    private const val CORRUPT_BACKUP_PREFIX =
        "pending_notification_taps_corrupt_backup"

    private data class QueueRead(
        val queue: JSONArray,
        val wasQuarantined: Boolean = false,
    )

    @Synchronized
    fun enqueue(context: Context, payload: String): String? {
        if (payload.isBlank()) return null
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val read = readQueue(prefs) ?: return null
        if (read.queue.length() >= MAX_ITEMS) {
            Log.e(TAG, "Queue is full; refusing to drop an unacknowledged event")
            return null
        }

        val id = "${System.currentTimeMillis()}_${System.nanoTime()}"
        read.queue.put(JSONObject().put("id", id).put("payload", payload))
        val saved = prefs.edit().putString(QUEUE_KEY, read.queue.toString()).commit()
        if (!saved) {
            Log.e(TAG, "Could not persist notification tap: $payload")
            return null
        }
        return id
    }

    @Synchronized
    fun peek(context: Context): List<Map<String, String>> {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val read = readQueue(prefs) ?: return emptyList()
        val queue = read.queue

        // Migrate the one-item queue used by the previous app version. The
        // legacy value is removed only after the replacement queue is durable.
        val legacyPayload = prefs.getString(LEGACY_KEY, null)
        if (!legacyPayload.isNullOrBlank()) {
            if (queue.length() >= MAX_ITEMS) {
                Log.e(TAG, "Cannot migrate legacy tap because the queue is full")
            } else {
                val legacyId = "${System.currentTimeMillis()}_${System.nanoTime()}_legacy"
                queue.put(JSONObject().put("id", legacyId).put("payload", legacyPayload))
                val migrated = prefs.edit()
                    .putString(QUEUE_KEY, queue.toString())
                    .remove(LEGACY_KEY)
                    .commit()
                if (!migrated) {
                    queue.remove(queue.length() - 1)
                    Log.e(TAG, "Could not migrate pending notification tap")
                }
            }
        }

        return (0 until queue.length()).mapNotNull { index ->
            val entry = queue.optJSONObject(index) ?: return@mapNotNull null
            val id = entry.optString("id").takeIf { it.isNotBlank() }
                ?: return@mapNotNull null
            val payload = entry.optString("payload").takeIf { it.isNotBlank() }
                ?: return@mapNotNull null
            mapOf("id" to id, "payload" to payload)
        }
    }

    @Synchronized
    fun acknowledge(context: Context, id: String): Boolean {
        if (id.isBlank()) return false
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val read = readQueue(prefs) ?: return false
        // A malformed original queue has just been quarantined. Do not claim
        // that an ACK removed an item from that damaged queue; the host may
        // safely retry this ACK, which becomes idempotent against the empty queue.
        if (read.wasQuarantined) return false

        val remaining = JSONArray()
        for (index in 0 until read.queue.length()) {
            val entry = read.queue.optJSONObject(index) ?: continue
            if (entry.optString("id") != id) remaining.put(entry)
        }
        // A repeated ACK is a safe no-op. Persisting the normalized queue still
        // confirms that storage is writable and avoids an ambiguous result.
        val saved = prefs.edit().putString(QUEUE_KEY, remaining.toString()).commit()
        if (!saved) Log.e(TAG, "Could not persist notification tap ACK for $id")
        return saved
    }

    private fun readQueue(prefs: SharedPreferences): QueueRead? {
        val raw = prefs.getString(QUEUE_KEY, "[]") ?: "[]"
        return try {
            QueueRead(JSONArray(raw))
        } catch (error: Exception) {
            // Do not throw away malformed bytes: archive them before resetting
            // the active queue. A failed quarantine leaves the original value
            // untouched and blocks enqueue/ACK until storage is writable.
            val backupKey = if (!prefs.contains(CORRUPT_BACKUP_PREFIX)) {
                CORRUPT_BACKUP_PREFIX
            } else {
                "${CORRUPT_BACKUP_PREFIX}_${System.currentTimeMillis()}_${System.nanoTime()}"
            }
            val quarantined = prefs.edit()
                .putString(backupKey, raw)
                .putString(QUEUE_KEY, "[]")
                .commit()
            if (!quarantined) {
                Log.e(TAG, "Could not quarantine malformed notification queue", error)
                null
            } else {
                Log.e(TAG, "Malformed notification queue archived in $backupKey", error)
                QueueRead(JSONArray(), wasQuarantined = true)
            }
        }
    }
}
