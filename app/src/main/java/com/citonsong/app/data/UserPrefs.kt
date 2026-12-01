package com.citonsong.app.data

import android.content.Context
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.floatPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.core.stringSetPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import com.citonsong.app.data.model.HistoryEntry
import com.citonsong.app.data.model.UiSettings
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import kotlinx.serialization.json.Json

private val Context.dataStore by preferencesDataStore(name = "user_prefs")

class UserPrefs(private val context: Context) {

    private val json = Json { ignoreUnknownKeys = true }

    private object Keys {
        val FAVORITES = stringSetPreferencesKey("favorites")
        val HISTORY = stringPreferencesKey("history")
        val ELDER_MODE = booleanPreferencesKey("elder_mode")
        val SHOW_PINYIN = booleanPreferencesKey("show_pinyin")
        val SHOW_MANDARIN = booleanPreferencesKey("show_mandarin")
        val SPEED = floatPreferencesKey("speed")
    }

    val favorites: Flow<Set<Long>> = context.dataStore.data.map { prefs ->
        prefs[Keys.FAVORITES]?.mapNotNull { it.toLongOrNull() }?.toSet() ?: emptySet()
    }

    val history: Flow<List<HistoryEntry>> = context.dataStore.data.map { prefs ->
        prefs[Keys.HISTORY]?.let { text ->
            runCatching { json.decodeFromString<List<HistoryEntry>>(text) }.getOrDefault(emptyList())
        } ?: emptyList()
    }

    val settings: Flow<UiSettings> = context.dataStore.data.map { prefs ->
        UiSettings(
            elderMode = prefs[Keys.ELDER_MODE] ?: false,
            showPinyin = prefs[Keys.SHOW_PINYIN] ?: true,
            showMandarin = prefs[Keys.SHOW_MANDARIN] ?: true,
            playbackSpeed = prefs[Keys.SPEED] ?: 1.0f
        )
    }

    suspend fun toggleFavorite(trackId: Long) {
        context.dataStore.edit { prefs ->
            val current = prefs[Keys.FAVORITES]?.mapNotNull { it.toLongOrNull() }?.toSet() ?: emptySet()
            prefs[Keys.FAVORITES] = (if (trackId in current) current - trackId else current + trackId)
                .map { it.toString() }.toSet()
        }
    }

    suspend fun addHistory(trackId: Long) {
        context.dataStore.edit { prefs ->
            val entries = prefs[Keys.HISTORY]?.let {
                runCatching { json.decodeFromString<List<HistoryEntry>>(it) }.getOrDefault(emptyList())
            } ?: emptyList()
            val updated = (listOf(HistoryEntry(trackId, System.currentTimeMillis())) +
                entries.filterNot { it.trackId == trackId }).take(50)
            prefs[Keys.HISTORY] = json.encodeToString(updated)
        }
    }

    suspend fun setElderMode(value: Boolean) = context.dataStore.edit { it[Keys.ELDER_MODE] = value }

    suspend fun setShowPinyin(value: Boolean) = context.dataStore.edit { it[Keys.SHOW_PINYIN] = value }

    suspend fun setShowMandarin(value: Boolean) = context.dataStore.edit { it[Keys.SHOW_MANDARIN] = value }

    suspend fun setSpeed(value: Float) = context.dataStore.edit { it[Keys.SPEED] = value }
}