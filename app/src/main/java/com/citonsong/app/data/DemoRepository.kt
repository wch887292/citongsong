package com.citonsong.app.data

import android.content.Context
import com.citonsong.app.data.model.Instrument
import com.citonsong.app.data.model.Track
import kotlinx.serialization.json.Json

class DemoRepository(private val context: Context) {

    private val json = Json { ignoreUnknownKeys = true }

    @Volatile
    private var tracksCache: List<Track>? = null

    @Volatile
    private var instrumentsCache: List<Instrument>? = null

    fun loadTracks(): List<Track> {
        tracksCache?.let { return it }
        synchronized(this) {
            tracksCache?.let { return it }
            val text = context.assets.open("demo/tracks.json").bufferedReader().use { it.readText() }
            val loaded = json.decodeFromString<List<Track>>(text)
            tracksCache = loaded
            return loaded
        }
    }

    fun loadInstruments(): List<Instrument> {
        instrumentsCache?.let { return it }
        synchronized(this) {
            instrumentsCache?.let { return it }
            val text = context.assets.open("demo/instruments.json").bufferedReader().use { it.readText() }
            val loaded = json.decodeFromString<List<Instrument>>(text)
            instrumentsCache = loaded
            return loaded
        }
    }

    fun trackById(id: Long): Track? = loadTracks().firstOrNull { it.id == id }

    fun tracksByType(type: String): List<Track> = loadTracks().filter { it.type == type }

    fun search(query: String): List<Track> {
        val q = query.trim()
        if (q.isEmpty()) return emptyList()
        return loadTracks().filter {
            it.titleZh.contains(q) || it.titleMandarin.contains(q) ||
                it.titlePinyin.contains(q, ignoreCase = true) || it.artist.contains(q)
        }
    }
}