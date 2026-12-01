package com.citonsong.app.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Density

val CitongRed = Color(0xFFA63A2E)
val SeaBlue = Color(0xFF2C5F8A)
val BrickGold = Color(0xFFB98A3D)
val WarmWhite = Color(0xFFFAF6F0)
val Ink = Color(0xFF2B2622)

private val LightColors = lightColorScheme(
    primary = CitongRed,
    onPrimary = Color.White,
    primaryContainer = Color(0xFFF3D9CF),
    onPrimaryContainer = Color(0xFF3B0E08),
    secondary = SeaBlue,
    onSecondary = Color.White,
    secondaryContainer = Color(0xFFD6E3EF),
    onSecondaryContainer = Color(0xFF0B2438),
    tertiary = BrickGold,
    background = WarmWhite,
    onBackground = Ink,
    surface = Color.White,
    onSurface = Ink,
    surfaceVariant = Color(0xFFF1E8DC),
    onSurfaceVariant = Color(0xFF5C534B)
)

private val DarkColors = darkColorScheme(
    primary = Color(0xFFE8A193),
    onPrimary = Color(0xFF44120B),
    secondary = Color(0xFFA9C6DE),
    background = Color(0xFF1C1714),
    surface = Color(0xFF241E1A),
    surfaceVariant = Color(0xFF3A322C)
)

@Composable
fun CitonSongTheme(
    elderMode: Boolean = false,
    darkTheme: Boolean = isSystemInDarkTheme(),
    content: @Composable () -> Unit
) {
    val colorScheme = if (darkTheme) DarkColors else LightColors
    val density = LocalDensity.current
    val scaledDensity = if (elderMode) {
        Density(density.density, density.fontScale * 1.25f)
    } else {
        density
    }
    CompositionLocalProvider(LocalDensity provides scaledDensity) {
        MaterialTheme(colorScheme = colorScheme, content = content)
    }
}