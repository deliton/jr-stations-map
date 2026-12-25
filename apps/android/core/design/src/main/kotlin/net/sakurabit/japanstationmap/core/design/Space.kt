package net.sakurabit.japanstationmap.core.design

import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

object Space {
    val pt2 = 2.dp
    val pt3 = 3.dp
    val pt4 = 4.dp
    val pt5 = 5.dp
    val pt6 = 6.dp
    val pt8 = 8.dp
    val pt9 = 9.dp
    val pt10 = 10.dp
    val pt12 = 12.dp
    val pt14 = 14.dp
    val pt16 = 16.dp
    val pt18 = 18.dp
    val pt20 = 20.dp
    val pt24 = 24.dp
    val pt28 = 28.dp
    val pt32 = 32.dp
    val pt40 = 40.dp

    val scale: List<Pair<String, Dp>> =
        listOf(
            pt2, pt3, pt4, pt5, pt6, pt8, pt9, pt10, pt12, pt14, pt16, pt18, pt20, pt24, pt28, pt32, pt40,
        ).map { "space-${it.value.toInt()}" to it }
}

object Radius {
    val pt2 = 2.dp
    val pt3 = 3.dp
    val pt6 = 6.dp
    val pt8 = 8.dp
    val pt10 = 10.dp
    val pt11 = 11.dp
    val pt12 = 12.dp
    val pt14 = 14.dp
    val pt16 = 16.dp
    val pt18 = 18.dp
    val pt24 = 24.dp
    val full = 9999.dp

    val scale: List<Pair<String, Dp>> =
        listOf(pt2, pt3, pt6, pt8, pt10, pt11, pt12, pt14, pt16, pt18, pt24)
            .map { "radius-${it.value.toInt()}" to it } + ("radius-full" to full)
}

object Size {
    val hit = 44.dp
    val button = 50.dp
    val buttonLarge = 52.dp
    val buttonXL = 54.dp
    val buttonSmall = 40.dp
    val fab = 48.dp
    val searchField = 48.dp
    val tile = 40.dp
    val tileLarge = 44.dp
    val iconXS = 14.dp
    val iconSM = 16.dp
    val icon2XS = 12.dp
    val iconMD = 18.dp
    val icon = 20.dp
    val iconLG = 22.dp
    val filter = 56.dp
    val pin = 30.dp
    val pinLarge = 38.dp
    val stationDot = 23.dp
    val hub = 54.dp
    val emptyPhotoIcon = 88.dp

    val scale: List<Pair<String, Dp>> =
        listOf(
            "size-hit" to hit,
            "size-button" to button,
            "size-button-lg" to buttonLarge,
            "size-button-xl" to buttonXL,
            "size-button-sm" to buttonSmall,
            "size-fab" to fab,
            "size-search-field" to searchField,
            "size-tile" to tile,
            "size-tile-lg" to tileLarge,
            "icon-2xs" to icon2XS,
            "icon-xs" to iconXS,
            "icon-sm" to iconSM,
            "icon-md" to iconMD,
            "icon" to icon,
            "icon-lg" to iconLG,
            "size-filter" to filter,
            "size-pin" to pin,
            "size-pin-lg" to pinLarge,
            "size-station-dot" to stationDot,
            "size-hub" to hub,
            "size-empty-photo-icon" to emptyPhotoIcon,
        )
}
