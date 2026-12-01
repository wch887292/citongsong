package com.citonsong.app.media

import android.content.ComponentName
import android.content.Context
import android.util.Log
import androidx.core.content.ContextCompat
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.Player
import androidx.media3.session.MediaController
import androidx.media3.session.SessionToken
import com.citonsong.app.data.model.Track
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

data class PlaybackUiState(
    val controllerReady: Boolean = false,
    val connectionError: Boolean = false,
    val currentTrackId: Long? = null,
    val isPlaying: Boolean = false,

    val durationMs: Long = 0,
    val speed: Float = 1.0f,
    val repeatMode: Int = Player.REPEAT_MODE_OFF,
    val queue: List<Long> = emptyList(),
    val currentIndex: Int = -1
)

class PlayerConnection(context: Context, private val scope: CoroutineScope) {

    private val _uiState = MutableStateFlow(PlaybackUiState())
    val uiState: StateFlow<PlaybackUiState> = _uiState.asStateFlow()

    // P1-A8：进度独立成流。positionMs 每 200ms 刷新一次，若混入 uiState 会驱动
    // 播放页整页重组；拆出后仅进度条/时间文本/歌词订阅此流，其余 UI 不再高频重组。
    private val _positionMs = MutableStateFlow(0L)
    val positionMs: StateFlow<Long> = _positionMs.asStateFlow()

    private var controller: MediaController? = null
    private val controllerFuture = MediaController.Builder(
        context,
        SessionToken(context, ComponentName(context, PlaybackService::class.java))
    ).buildAsync()

    // P1-A4：controller 尚未连上时的待播请求，连接成功后自动补播
    private var pendingPlay: Pair<List<Track>, Int>? = null

    init {
        controllerFuture.addListener({
            // P1-A3：连接失败不再让 future.get() 抛异常击穿，转成 UI 错误态
            runCatching { controllerFuture.get() }
                .onSuccess { c ->
                    controller = c
                    c.addListener(object : Player.Listener {
                        override fun onIsPlayingChanged(isPlaying: Boolean) {
                            update { it.copy(isPlaying = isPlaying) }
                        }

                        override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                            update {
                                it.copy(
                                    currentTrackId = mediaItem?.mediaId?.toLongOrNull(),
                                    durationMs = c.duration.coerceAtLeast(0)
                                )
                            }
                            _positionMs.value = 0
                            refreshQueue()
                        }

                        // P1-A5：暂停态切歌时 duration 可能尚未同步，READY 时补一次刷新
                        override fun onPlaybackStateChanged(playbackState: Int) {
                            if (playbackState == Player.STATE_READY) {
                                update { it.copy(durationMs = c.duration.coerceAtLeast(0)) }
                            }
                        }

                        override fun onPlaybackParametersChanged(playbackParameters: androidx.media3.common.PlaybackParameters) {
                            update { it.copy(speed = playbackParameters.speed) }
                        }

                        override fun onRepeatModeChanged(repeatMode: Int) {
                            update { it.copy(repeatMode = repeatMode) }
                        }
                    })
                    update { it.copy(controllerReady = true) }
                    refreshQueue()
                    scope.launch { pollPosition(c) }
                    pendingPlay?.let { (tracks, startIndex) -> doPlay(c, tracks, startIndex) }
                    pendingPlay = null
                }
                .onFailure { e ->
                    Log.e("PlayerConnection", "MediaController connect failed", e)
                    update { it.copy(controllerReady = false, connectionError = true) }
                }
        }, ContextCompat.getMainExecutor(context))
    }

    private fun update(transform: (PlaybackUiState) -> PlaybackUiState) {
        _uiState.value = transform(_uiState.value)
    }

    private suspend fun pollPosition(c: MediaController) {
        while (scope.isActive) {
            delay(200)
            if (c.isPlaying) {
                _positionMs.value = c.currentPosition.coerceAtLeast(0)
                update { it.copy(durationMs = c.duration.coerceAtLeast(0)) }
            }
        }
    }

    private fun refreshQueue() {
        val c = controller ?: return
        val ids = (0 until c.mediaItemCount).mapNotNull { c.getMediaItemAt(it).mediaId.toLongOrNull() }
        update { it.copy(queue = ids, currentIndex = c.currentMediaItemIndex) }
    }

    fun playTracks(tracks: List<Track>, startIndex: Int) {
        val c = controller
        if (c == null) {
            // P1-A4：未连接时不再静默丢弃，记录待播请求，连接成功后补播
            pendingPlay = tracks to startIndex
            return
        }
        doPlay(c, tracks, startIndex)
    }

    private fun doPlay(c: MediaController, tracks: List<Track>, startIndex: Int) {
        val items = tracks.map { t ->
            MediaItem.Builder()
                .setUri(t.audioPath)
                .setMediaId(t.id.toString())
                .setMediaMetadata(
                    MediaMetadata.Builder()
                        .setTitle(t.titleZh)
                        .setArtist(t.artist)
                        .setAlbumTitle(t.album)
                        .build()
                )
                .build()
        }
        c.setMediaItems(items, startIndex.coerceIn(0, (items.size - 1).coerceAtLeast(0)), 0)
        c.prepare()
        c.play()
        refreshQueue()
    }

    fun togglePlayPause() {
        controller?.let { if (it.isPlaying) it.pause() else it.play() }
    }

    fun next() {
        controller?.seekToNextMediaItem()
    }

    fun previous() {
        controller?.let {
            if (it.currentPosition > 3000) it.seekTo(0) else it.seekToPreviousMediaItem()
        }
    }

    fun seekTo(positionMs: Long) {
        val c = controller ?: return
        // P1-A6：钳制到 [0, duration]，防止越界 seek（如歌词行时间超出音频时长）
        val clamped = positionMs.coerceIn(0L, c.duration.coerceAtLeast(0L))
        c.seekTo(clamped)
        _positionMs.value = clamped
    }

    fun setSpeed(speed: Float) {
        controller?.setPlaybackSpeed(speed)
    }

    fun cycleRepeatMode() {
        val c = controller ?: return
        val next = when (c.repeatMode) {
            Player.REPEAT_MODE_OFF -> Player.REPEAT_MODE_ALL
            Player.REPEAT_MODE_ALL -> Player.REPEAT_MODE_ONE
            else -> Player.REPEAT_MODE_OFF
        }
        c.repeatMode = next
    }

    fun jumpToQueueIndex(index: Int) {
        controller?.seekToDefaultPosition(index)
    }

    fun release() {
        MediaController.releaseFuture(controllerFuture)
    }
}