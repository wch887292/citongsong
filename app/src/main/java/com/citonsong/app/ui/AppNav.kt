package com.citonsong.app.ui

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.LibraryMusic
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.School
import androidx.compose.material.icons.outlined.Home
import androidx.compose.material.icons.outlined.LibraryMusic
import androidx.compose.material.icons.outlined.Person
import androidx.compose.material.icons.outlined.School
import androidx.compose.material3.Icon
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import com.citonsong.app.ui.components.MiniPlayerBar
import com.citonsong.app.ui.screens.AcademyScreen
import com.citonsong.app.ui.screens.HomeScreen
import com.citonsong.app.ui.screens.LibraryScreen
import com.citonsong.app.ui.screens.MineScreen
import com.citonsong.app.ui.screens.PlayerScreen

private data class TabItem(
    val route: String,
    val label: String,
    val selectedIcon: ImageVector,
    val unselectedIcon: ImageVector
)

private val tabs = listOf(
    TabItem("home", "首页", Icons.Filled.Home, Icons.Outlined.Home),
    TabItem("library", "曲库", Icons.Filled.LibraryMusic, Icons.Outlined.LibraryMusic),
    TabItem("academy", "学堂", Icons.Filled.School, Icons.Outlined.School),
    TabItem("mine", "我的", Icons.Filled.Person, Icons.Outlined.Person)
)

@Composable
fun AppNav(vm: PlayerViewModel) {
    val navController = rememberNavController()
    val backStackEntry by navController.currentBackStackEntryAsState()
    val currentRoute = backStackEntry?.destination?.route ?: "home"
    val playback by vm.playback.collectAsStateWithLifecycle()
    // P2：订阅 tracks 流再反查当前曲目，避免 tracks 未就绪时迷你播放条偶发不显示
    val tracks by vm.tracks.collectAsStateWithLifecycle()
    val currentTrack = tracks.firstOrNull { it.id == playback.currentTrackId }

    Scaffold(
        bottomBar = {
            if (tabs.any { it.route == currentRoute }) {
                Column {
                    if (currentTrack != null) {
                        MiniPlayerBar(
                            track = currentTrack,
                            isPlaying = playback.isPlaying,
                            onToggle = vm::togglePlayPause,
                            onOpen = { navController.navigate("player") }
                        )
                    }
                    NavigationBar {
                        tabs.forEach { tab ->
                            val selected = currentRoute == tab.route
                            NavigationBarItem(
                                selected = selected,
                                onClick = {
                                    navController.navigate(tab.route) {
                                        popUpTo(navController.graph.findStartDestination().id) {
                                            saveState = true
                                        }
                                        launchSingleTop = true
                                        restoreState = true
                                    }
                                },
                                icon = {
                                    Icon(
                                        if (selected) tab.selectedIcon else tab.unselectedIcon,
                                        contentDescription = tab.label
                                    )
                                },
                                label = { Text(tab.label) }
                            )
                        }
                    }
                }
            }
        }
    ) { padding ->
        NavHost(
            navController = navController,
            startDestination = "home",
            modifier = Modifier.padding(padding)
        ) {
            composable("home") { HomeScreen(vm, navController) }
            composable("library") { LibraryScreen(vm) }
            composable("academy") { AcademyScreen(vm) }
            composable("mine") { MineScreen(vm) }
            composable("player") { PlayerScreen(vm) { navController.popBackStack() } }
        }
    }
}