package com.citonsong.app.ui.screens

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.citonsong.app.R
import com.citonsong.app.ui.PlayerViewModel
import com.citonsong.app.ui.components.SectionHeader
import com.citonsong.app.ui.components.TrackRow

@Composable
fun MineScreen(vm: PlayerViewModel) {
    val tracks by vm.tracks.collectAsStateWithLifecycle()
    val favorites by vm.favorites.collectAsStateWithLifecycle()
    val history by vm.history.collectAsStateWithLifecycle()
    val settings by vm.settings.collectAsStateWithLifecycle()
    val playback by vm.playback.collectAsStateWithLifecycle()

    val favoriteTracks = tracks.filter { it.id in favorites }
    // P2：基于已订阅的 tracks 反查，避免 tracks 未就绪时最近播放偶发缺项
    val recentTracks = history.mapNotNull { h -> tracks.firstOrNull { it.id == h.trackId } }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
    ) {
        SectionHeader("我的收藏")
        if (favoriteTracks.isEmpty()) {
            Text(
                text = "还没有收藏，去曲库发现好曲吧",
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(horizontal = 16.dp, vertical = 4.dp)
            )
        } else {
            favoriteTracks.forEach { track ->
                TrackRow(
                    track = track,
                    isCurrent = playback.currentTrackId == track.id,
                    isFavorite = true,
                    onPlay = { vm.playTrack(track) },
                    onToggleFavorite = { vm.toggleFavorite(track.id) }
                )
            }
        }
        SectionHeader("最近播放")
        if (recentTracks.isEmpty()) {
            Text(
                text = "暂无播放记录",
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(horizontal = 16.dp, vertical = 4.dp)
            )
        } else {
            recentTracks.take(10).forEach { track ->
                TrackRow(
                    track = track,
                    isCurrent = playback.currentTrackId == track.id,
                    isFavorite = track.id in favorites,
                    onPlay = { vm.playTrack(track) },
                    onToggleFavorite = { vm.toggleFavorite(track.id) }
                )
            }
        }
        SectionHeader("设置")
        SettingRow(
            title = "长辈模式",
            description = "更大字号与更易触达的控件",
            checked = settings.elderMode,
            onChange = { vm.setElderMode(it) }
        )
        SettingRow(
            title = "拼音对照行",
            description = "歌词同步显示台罗拼音",
            checked = settings.showPinyin,
            onChange = { vm.setShowPinyin(it) }
        )
        SettingRow(
            title = "释义对照行",
            description = "歌词同步显示普通话释义",
            checked = settings.showMandarin,
            onChange = { vm.setShowMandarin(it) }
        )
        Spacer(Modifier.height(16.dp))
        Text(
            text = stringResource(R.string.demo_notice),
            style = MaterialTheme.typography.labelSmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.padding(16.dp)
        )
        Spacer(Modifier.height(24.dp))
    }
}

@Composable
private fun SettingRow(
    title: String,
    description: String,
    checked: Boolean,
    onChange: (Boolean) -> Unit
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp, vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Column(Modifier.weight(1f)) {
            Text(text = title, style = MaterialTheme.typography.bodyLarge)
            Text(
                text = description,
                style = MaterialTheme.typography.labelSmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
        }
        Switch(checked = checked, onCheckedChange = onChange)
    }
}