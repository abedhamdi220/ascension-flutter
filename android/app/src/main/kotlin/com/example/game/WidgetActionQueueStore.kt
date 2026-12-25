package com.example.game

import android.content.Context
import android.content.SharedPreferences
import android.util.Log
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/**
 * Durable FIFO for launcher-widget actions. A tap is removed only after Flutter
 * confirms it has completed handling the action.
 */
internal object WidgetActionQueueStore {
    private const val TAG = "WidgetActionQueue"
    private const val QUEUE_KEY = "pending_action_queue"
    private const val MAX_ITEMS = 256
    private const val CORRUPT_BACKUP_KEY = "pending_action_queue_corrupt_backup"
    private const val QUARANTINE_PENDING_KEY = "pending_action_queue_quarantine_pending"
    private val lock = Any()

    private data class QueueRead(
        val queue: JSONArray,
        val wasLegacy: Boolean = false,
        val wasQuarantined: Boolean = false,
    )

    fun enqueue(context: Context, action: String): String? = synchronized(lock) {
        if (action != AscensionFocusWidgetProvider.ACTION_SPEND &&
            action != AscensionFocusWidgetProvider.ACTION_RECOVER
        ) return null

        val prefs = preferences(context)
        val read = readQueue(prefs) ?: return null

        // If peek()/acknowledge() discovered malformed data earlier, preserve
        // one fail-closed enqueue attempt after quarantine. Consume this marker
        // only from enqueue(), so inspection calls cannot silently clear it.
        val quarantinePending = prefs.getBoolean(QUARANTINE_PENDING_KEY, false)
        if (read.wasQuarantined || quarantinePending) {
            if (quarantinePending &&
                !prefs.edit().remove(QUARANTINE_PENDING_KEY).commit()
            ) {
                Log.e(TAG, "Could not clear widget queue quarantine marker")
            }
            Log.e(TAG, "Queue was quarantined; refusing this widget action")
            return null
        }

        if (read.queue.length() >= MAX_ITEMS) {
            Log.e(TAG, "Queue is full; refusing to drop an action")
            return null
        }
        val id = "${System.currentTimeMillis()}_${System.nanoTime()}"
        read.queue.put(JSONObject().put("id", id).put("action", action))
        if (!prefs.edit().putString(QUEUE_KEY, read.queue.toString()).commit()) {
            Log.e(TAG, "Could not persist widget action: $action")
            return null
        }
        id
    }

    fun peek(context: Context): List<Map<String, String>> = synchronized(lock) {
        val prefs = preferences(context)
        val read = readQueue(prefs) ?: return emptyList()
        if (read.wasQuarantined) return emptyList()
        if (read.wasLegacy &&
            !prefs.edit().putString(QUEUE_KEY, read.queue.toString()).commit()
        ) {
            Log.e(TAG, "Could not migrate legacy widget-action queue")
            return emptyList()
        }
        (0 until read.queue.length()).mapNotNull { index ->
            val entry = read.queue.optJSONObject(index) ?: return@mapNotNull null
            val id = entry.optString("id").takeIf { it.isNotBlank() }
                ?: return@mapNotNull null
            val action = entry.optString("action").takeIf(::isKnownAction)
                ?: return@mapNotNull null
            mapOf("id" to id, "action" to action)
        }
    }

    fun acknowledge(context: Context, id: String): Boolean = synchronized(lock) {
        if (id.isBlank()) return false
        val prefs = preferences(context)
        val read = readQueue(prefs) ?: return false
        if (read.wasQuarantined) return false
        val remaining = JSONArray()
        for (index in 0 until read.queue.length()) {
            val entry = read.queue.optJSONObject(index) ?: continue
            if (entry.optString("id") != id) remaining.put(entry)
        }
        val saved = prefs.edit().putString(QUEUE_KEY, remaining.toString()).commit()
        if (!saved) Log.e(TAG, "Could not persist widget action ACK for $id")
        saved
    }

    private fun readQueue(prefs: SharedPreferences): QueueRead? {
        val raw = prefs.getString(QUEUE_KEY, "[]") ?: "[]"
        return try {
            if (raw.trimStart().startsWith("[")) {
                val queue = JSONArray(raw)
                for (index in 0 until queue.length()) {
                    val entry = queue.optJSONObject(index)
                        ?: throw JSONException("Invalid widget queue entry at $index")
                    if (entry.optString("id").isBlank() ||
                        !isKnownAction(entry.optString("action"))
                    ) throw JSONException("Invalid widget queue entry at $index")
                }
                QueueRead(queue)
            } else {
                // Migrate the previous `id:action,id:action` representation.
                val queue = JSONArray()
                if (raw.isNotBlank()) {
                    raw.split(',').forEach { token ->
                        val separator = token.indexOf(':')
                        if (separator <= 0 || separator == token.lastIndex) {
                            throw JSONException("Malformed legacy widget action")
                        }
                        val id = token.substring(0, separator)
                        val action = token.substring(separator + 1)
                        if (id.isBlank() || !isKnownAction(action)) {
                            throw JSONException("Malformed legacy widget action")
                        }
                        queue.put(JSONObject().put("id", id).put("action", action))
                    }
                }
                QueueRead(queue, wasLegacy = true)
            }
        } catch (error: Exception) {
            val backupKey = if (!prefs.contains(CORRUPT_BACKUP_KEY)) {
                CORRUPT_BACKUP_KEY
            } else {
                "${CORRUPT_BACKUP_KEY}_${System.currentTimeMillis()}_${System.nanoTime()}"
            }
            val saved = prefs.edit()
                .putString(backupKey, raw)
                .putString(QUEUE_KEY, "[]")
                .putBoolean(QUARANTINE_PENDING_KEY, true)
                .commit()
            if (!saved) {
                Log.e(TAG, "Could not quarantine malformed widget action queue", error)
                null
            } else {
                Log.e(TAG, "Malformed widget action queue archived in $backupKey", error)
                QueueRead(JSONArray(), wasQuarantined = true)
            }
        }
    }

    private fun preferences(context: Context): SharedPreferences =
        context.getSharedPreferences(
            AscensionFocusWidgetProvider.PREFS_NAME,
            Context.MODE_PRIVATE,
        )

    private fun isKnownAction(action: String): Boolean =
        action == AscensionFocusWidgetProvider.ACTION_SPEND ||
            action == AscensionFocusWidgetProvider.ACTION_RECOVER
}
