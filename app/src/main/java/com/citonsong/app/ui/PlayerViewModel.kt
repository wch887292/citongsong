package com.citonsong.app.ui

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import androidx.media3.common.Player
import com.citonsong.app.CitonSongApp
import com.citonsong.app.data.model.HistoryEntry
import com.citonsong.app.data.model.Instrument
import com.citonsong.app.data.model.Track
import com.citonsong.app.data.model.UiSettings
import com.citonsong.app.media.PlaybackUiState
import com.citonsong.app.media.PlayerConnection
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.flowOn
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch

class PlayerViewModel(app: Application) : AndroidViewModel(app) {

    private val container = (app as CitonSongApp).container
    private val connection = PlayerConnection(app, viewModelScope)

    val playback: StateFlow<PlaybackUiState> = connection.uiState

    // P1-A8：播放进度独立流，仅进度条/时间文本/歌词订阅，避免高频重组整页
    val positionMs: StateFlow<Long> = connection.positionMs

    init {
        // 恢复持久化的倍速设置（P1-A2）：避免重启后倍速回到默认
        viewModelScope.launch {
            val saved = runCatching { container.userPrefs.settings.first().playbackSpeed }
                .getOrDefault(1.0f)
            if (saved != 1.0f) connection.setSpeed(saved)
        }
    }

    // P1-A1：200 条 JSON 解析移到 IO 线程，避免首屏主线程卡顿；
    // 解析失败兜底为空列表，不让 App 崩溃（演示稳定性优先）
    val tracks: StateFlow<List<Track>> = flow {
        emit(runCatching { container.demoRepository.loadTracks() }.getOrDefault(emptyList()))
    }
        .flowOn(Dispatchers.IO)
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())

    val instruments: StateFlow<List<Instrument>> = flow {
        emit(runCatching { container.demoRepository.loadInstruments() }.getOrDefault(emptyList()))
    }
        .flowOn(Dispatchers.IO)
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())

    val favorites: StateFlow<Set<Long>> = container.userPrefs.favorites
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptySet())

    val history: StateFlow<List<HistoryEntry>> = container.userPrefs.history
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())

    val settings: StateFlow<UiSettings> = container.userPrefs.settings
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), UiSettings())

    // P2：曲库滚门标签（利用 76 条滚门数据，供曲库二级筛选）
    val gunmenTags: StateFlow<List<String>> = tracks
        .map { list -> list.mapNotNull { it.gunmen }.distinct() }
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())

    fun trackById(id: Long?): Track? = tracks.value.firstOrNull { it.id == id }

    fun playTrack(track: Track) {
        connection.playTracks(listOf(track), 0)
        markHistory(track.id)
    }

    fun playQueue(list: List<Track>, startIndex: Int) {
        connection.playTracks(list, startIndex)
        list.getOrNull(startIndex)?.let { markHistory(it.id) }
    }

    fun togglePlayPause() = connection.togglePlayPause()

    fun next() = connection.next()

    fun previous() = connection.previous()

    fun seekTo(positionMs: Long) = connection.seekTo(positionMs)

    fun setSpeed(speed: Float) {
        connection.setSpeed(speed)
        viewModelScope.launch { runCatching { container.userPrefs.setSpeed(speed) } }
    }

    fun cycleRepeatMode() = connection.cycleRepeatMode()

    fun jumpToQueueIndex(index: Int) = connection.jumpToQueueIndex(index)

    fun toggleFavorite(trackId: Long) = viewModelScope.launch {
        container.userPrefs.toggleFavorite(trackId)
    }

    private fun markHistory(id: Long) = viewModelScope.launch {
        container.userPrefs.addHistory(id)
    }

    fun setElderMode(value: Boolean) = viewModelScope.launch { container.userPrefs.setElderMode(value) }

    fun setShowPinyin(value: Boolean) = viewModelScope.launch { container.userPrefs.setShowPinyin(value) }

    fun setShowMandarin(value: Boolean) = viewModelScope.launch { container.userPrefs.setShowMandarin(value) }

    override fun onCleared() {
        connection.release()
        super.onCleared()
    }
}
