package com.citonsong.app.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.navigation.NavController
import com.citonsong.app.R
import com.citonsong.app.data.model.Track
import com.citonsong.app.data.model.TrackTypes
import com.citonsong.app.ui.PlayerViewModel
import com.citonsong.app.ui.components.SectionHeader
import com.citonsong.app.ui.components.TrackRow
import com.citonsong.app.ui.theme.CitongRed
import com.citonsong.app.ui.theme.SeaBlue
import java.time.LocalDate

@Composable
fun HomeScreen(vm: PlayerViewModel, navController: NavController) {
    val tracks by vm.tracks.collectAsStateWithLifecycle()
    val favorites by vm.favorites.collectAsStateWithLifecycle()
    val history by vm.history.collectAsStateWithLifecycle()
    val playback by vm.playback.collectAsStateWithLifecycle()

    val nanyinTracks = tracks.filter { it.type in TrackTypes.nanyinTypes }
    // P2：以当天 epoch 作为 remember key，跨天后每日一曲自动更新
    val todayEpoch = LocalDate.now().toEpochDay()
    val dailyTrack: Track? = remember(tracks, todayEpoch) {
        if (nanyinTracks.isEmpty()) null
        else nanyinTracks[(todayEpoch % nanyinTracks.size).toInt()]
    }
    val introTracks = nanyinTracks.take(3)
    val popTracks = tracks.filter { it.type == TrackTypes.POP }.take(3)
    // P2：基于已订阅的 tracks 反查，替代未订阅的 trackById（最近播放偶发缺项）
    val recentTracks = history.mapNotNull { h -> tracks.firstOrNull { it.id == h.trackId } }
        .distinctBy { it.id }
        .take(5)

    LazyColumn(modifier = Modifier.fillMaxSize()) {
        item {
            Text(
                text = stringResource(R.string.demo_notice),
                style = MaterialTheme.typography.labelSmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 8.dp)
            )
        }
        dailyTrack?.let { track ->
            item {
                DailyTrackCard(track = track, onPlay = { vm.playTrack(track) })
            }
        }
        item {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 4.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "按门类探索",
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold
                )
                OutlinedButton(onClick = { navController.navigate("library") }) {
                    Text("进入曲库")
                }
            }
        }
        item { SectionHeader("南音入门") }
        items(introTracks, key = { it.id }) { track ->
            TrackRow(
                track = track,
                isCurrent = playback.currentTrackId == track.id,
                isFavorite = track.id in favorites,
                onPlay = { vm.playQueue(introTracks, introTracks.indexOf(track)) },
                onToggleFavorite = { vm.toggleFavorite(track.id) }
            )
        }
        item { SectionHeader("闽南金曲") }
        items(popTracks, key = { it.id }) { track ->
            TrackRow(
                track = track,
                isCurrent = playback.currentTrackId == track.id,
                isFavorite = track.id in favorites,
                onPlay = { vm.playQueue(popTracks, popTracks.indexOf(track)) },
                onToggleFavorite = { vm.toggleFavorite(track.id) }
            )
        }
        if (recentTracks.isNotEmpty()) {
            item { SectionHeader("最近播放") }
            items(recentTracks, key = { it.id }) { track ->
                TrackRow(
                    track = track,
                    isCurrent = playback.currentTrackId == track.id,
                    isFavorite = track.id in favorites,
                    onPlay = { vm.playTrack(track) },
                    onToggleFavorite = { vm.toggleFavorite(track.id) }
                )
            }
        }
        item { Spacer(Modifier.height(24.dp)) }
    }
}

@Composable
private fun DailyTrackCard(track: Track, onPlay: () -> Unit) {
    Box(
        modifier = Modifier
            .padding(16.dp)
            .fillMaxWidth()
            .clip(RoundedCornerShape(18.dp))
            .background(Brush.linearGradient(listOf(CitongRed, SeaBlue)))
            .clickable(onClick = onPlay)
            .padding(20.dp)
    ) {
        Column {
            Text(
                text = "每日一曲 · ${LocalDate.now()}",
                style = MaterialTheme.typography.labelMedium,
                color = Color.White.copy(alpha = 0.85f)
            )
            Spacer(Modifier.height(6.dp))
            Text(
                text = track.titleZh,
                style = MaterialTheme.typography.headlineSmall,
                fontWeight = FontWeight.Bold,
                color = Color.White
            )
            Text(
                text = "${track.titleMandarin} · ${track.artist}",
                style = MaterialTheme.typography.bodySmall,
                color = Color.White.copy(alpha = 0.85f)
            )
            if (track.description.isNotBlank()) {
                Spacer(Modifier.height(8.dp))
                Text(
                    text = track.description,
                    style = MaterialTheme.typography.bodySmall,
                    color = Color.White.copy(alpha = 0.8f),
                    maxLines = 2
                )
            }
            Spacer(Modifier.height(12.dp))
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(
                    Icons.Filled.PlayArrow,
                    contentDescription = null,
                    tint = Color.White
                )
                Spacer(Modifier.width(4.dp))
                Text(
                    text = "立即聆听",
                    style = MaterialTheme.typography.labelLarge,
                    color = Color.White
                )
            }
        }
    }
}