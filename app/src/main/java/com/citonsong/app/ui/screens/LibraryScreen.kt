package com.citonsong.app.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.citonsong.app.data.model.GuanmenTags
import com.citonsong.app.data.model.TrackTypes
import com.citonsong.app.ui.PlayerViewModel
import com.citonsong.app.ui.components.TrackRow

@Composable
fun LibraryScreen(vm: PlayerViewModel) {
    val tracks by vm.tracks.collectAsStateWithLifecycle()
    val favorites by vm.favorites.collectAsStateWithLifecycle()
    val playback by vm.playback.collectAsStateWithLifecycle()

    var selectedType by remember { mutableStateOf<String?>(null) }
    var selectedGuanmen by remember { mutableStateOf<String?>(null) }
    // P2：启用滚门筛选（此前 gunmen 字段为死代码）
    val gunmenTags by vm.gunmenTags.collectAsStateWithLifecycle()
    var selectedGunmen by remember { mutableStateOf<String?>(null) }

    val filtered = tracks
        .filter { selectedType == null || it.type == selectedType }
        .filter { selectedGuanmen == null || it.guanmen == selectedGuanmen }
        .filter { selectedGunmen == null || it.gunmen == selectedGunmen }

    Column(modifier = Modifier.fillMaxSize()) {
        LazyRow(
            modifier = Modifier.padding(horizontal = 16.dp, vertical = 8.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            item {
                FilterChip(
                    selected = selectedType == null,
                    onClick = {
                        selectedType = null
                        selectedGuanmen = null
                        selectedGunmen = null
                    },
                    label = { Text("全部") }
                )
            }
            items(TrackTypes.displayNames.entries.toList()) { entry ->
                FilterChip(
                    selected = selectedType == entry.key,
                    onClick = {
                        selectedType = entry.key
                        selectedGuanmen = null
                        selectedGunmen = null
                    },
                    label = { Text(entry.value) }
                )
            }
        }
        if (selectedType in TrackTypes.nanyinTypes) {
            LazyRow(
                modifier = Modifier.padding(horizontal = 16.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                item {
                    FilterChip(
                        selected = selectedGuanmen == null,
                        onClick = { selectedGuanmen = null },
                        label = { Text("全部管门") }
                    )
                }
                items(GuanmenTags.all) { guanmen ->
                    FilterChip(
                        selected = selectedGuanmen == guanmen,
                        onClick = { selectedGuanmen = guanmen },
                        label = { Text(guanmen) }
                    )
                }
            }
            // P2：滚门二级筛选（利用 gunmen 字段数据）
            LazyRow(
                modifier = Modifier.padding(horizontal = 16.dp, vertical = 6.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                item {
                    FilterChip(
                        selected = selectedGunmen == null,
                        onClick = { selectedGunmen = null },
                        label = { Text("全部滚门") }
                    )
                }
                items(gunmenTags) { gunmen ->
                    FilterChip(
                        selected = selectedGunmen == gunmen,
                        onClick = { selectedGunmen = gunmen },
                        label = { Text(gunmen) }
                    )
                }
            }
        }
        LazyColumn(modifier = Modifier.fillMaxSize()) {
            items(filtered, key = { it.id }) { track ->
                TrackRow(
                    track = track,
                    isCurrent = playback.currentTrackId == track.id,
                    isFavorite = track.id in favorites,
                    onPlay = { vm.playQueue(filtered, filtered.indexOf(track)) },
                    onToggleFavorite = { vm.toggleFavorite(track.id) }
                )
            }
        }
    }
}