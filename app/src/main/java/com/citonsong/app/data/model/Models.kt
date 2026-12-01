package com.citonsong.app.data.model

import kotlinx.serialization.Serializable

@Serializable
data class Track(
    val id: Long,
    val titleZh: String,
    val titleMandarin: String,
    val titlePinyin: String,
    val type: String,
    val artist: String,
    val album: String,
    val dialect: String,
    val region: String,
    val audioPath: String,
    val durationMs: Int,
    val guanmen: String? = null,
    val gunmen: String? = null,
    val liaopai: String? = null,
    val description: String = "",
    val lyrics: List<LyricLine> = emptyList()
)

@Serializable
data class LyricLine(
    val startMs: Int,
    val endMs: Int,
    val hanzi: String,
    val pinyin: String,
    val mandarin: String
)

@Serializable
data class Instrument(
    val id: Long,
    val name: String,
    val groupName: String,
    val intro: String,
    val demoTrackId: Long? = null
)

@Serializable
data class HistoryEntry(
    val trackId: Long,
    val ts: Long
)

data class UiSettings(
    val elderMode: Boolean = false,
    val showPinyin: Boolean = true,
    val showMandarin: Boolean = true,
    val playbackSpeed: Float = 1.0f
)

object TrackTypes {
    const val NANYIN_ZHI = "nanyin_zhi"
    const val NANYIN_PU = "nanyin_pu"
    const val NANYIN_QU = "nanyin_qu"
    const val POP = "pop"
    const val OLDIE = "oldie"
    const val OPERA = "opera"
    const val FOLK = "folk"

    val displayNames: Map<String, String> = mapOf(
        NANYIN_ZHI to "南音·指",
        NANYIN_PU to "南音·谱",
        NANYIN_QU to "南音·曲",
        POP to "闽南语流行",
        OLDIE to "闽南语老歌",
        OPERA to "戏曲选段",
        FOLK to "歌谣童谣"
    )

    val nanyinTypes = listOf(NANYIN_ZHI, NANYIN_PU, NANYIN_QU)
}

object GuanmenTags {
    val all = listOf("五空管", "四空管", "五空四仪管", "倍思管")
}