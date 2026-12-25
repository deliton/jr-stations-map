package net.sakurabit.japanstationmap.feature.station

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.core.net.toUri
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.Photo
import net.sakurabit.japanstationmap.core.data.StationSummary
import net.sakurabit.japanstationmap.core.design.JRButton
import net.sakurabit.japanstationmap.core.design.JRButtonKind
import net.sakurabit.japanstationmap.core.design.JRIcons
import net.sakurabit.japanstationmap.core.design.PhotoCounter
import net.sakurabit.japanstationmap.core.design.PhotoPages
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.TitleBlock
import net.sakurabit.japanstationmap.core.design.TitleBlockText
import net.sakurabit.japanstationmap.core.design.rememberReveal
import net.sakurabit.japanstationmap.core.design.resolved
import net.sakurabit.japanstationmap.core.design.reveal

@Composable
internal fun StationSectionHeader(page: JourneyPage, slots: StationSlots, isAnimated: Boolean) {
    val density = LocalDensity.current
    var openMapWidth by remember { mutableStateOf(smallestOpenMapWidth) }
    val isDark = page.state.section == StationSection.History
    Box(Modifier.fillMaxWidth().onSizeChanged { page.headerHeight = it.height }) {
        SectionHeader(page, slots, openMapWidth, isAnimated)
        OpenMapButton(
            station = page.content.detail.summary,
            isOnDark = isDark,
            modifier = Modifier
                .align(Alignment.TopEnd)
                .padding(top = slots.topInset, end = Space.pt16)
                .onSizeChanged { openMapWidth = with(density) { it.width.toDp() }.coerceAtLeast(smallestOpenMapWidth) }
        )
    }
}

@Composable
private fun SectionHeader(page: JourneyPage, slots: StationSlots, openMapWidth: Dp, isAnimated: Boolean) {
    val content = page.content
    val detail = content.detail
    when (page.state.section) {
        StationSection.History ->
            StationHistoryHeader(HistoryHeader.of(content.history.story, detail), slots.topInset)

        StationSection.Explore ->
            slots.explore.header(ExploreHeaderSlot(content, slots.topInset, openMapWidth, slots.showsMap))

        StationSection.Overview ->
            Column(verticalArrangement = Arrangement.spacedBy(Space.pt16)) {
                StationPhotoHero(detail.photos, page.pin.stretch.dp)
                TitleBlock(
                    text = TitleBlockText(
                        eyebrow = StationFacts.eyebrow(detail),
                        name = detail.summary.name,
                        subtitle = StationFacts.subtitle(detail)
                    ),
                    modifier = Modifier.reveal(rememberReveal(order = 1, isAnimated = isAnimated))
                )
            }
    }
}

private val heroHeight = 260.dp
private val smallestOpenMapWidth = 130.dp

@Composable
internal fun StationPhotoHero(photos: List<Photo>, stretch: Dp = 0.dp) {
    var current by rememberSaveable { mutableIntStateOf(0) }
    Box(Modifier.fillMaxWidth().height(heroHeight + stretch).clipToBounds()) {
        PhotoPages(photos, current, onSelect = { current = it }, JRIcons.Train, Modifier.fillMaxSize())
        if (photos.size > 1) {
            PhotoCounter(
                index = current + 1,
                total = photos.size,
                modifier = Modifier.align(Alignment.BottomEnd).padding(Space.pt16).clearAndSetSemantics {}
            )
        }
    }
}

data class MapsLink(val defaultApp: String, val web: String) {
    fun open(opens: (String) -> Boolean): Boolean = listOf(defaultApp, web).any(opens)

    companion object {
        fun of(coordinate: Coordinate, name: String): MapsLink {
            val point = "${coordinate.latitude},${coordinate.longitude}"
            return MapsLink(
                defaultApp = "geo:$point?q=$point(${Uri.encode(name)})",
                web = "https://www.google.com/maps/search/?api=1&query=${Uri.encode(point)}"
            )
        }
    }
}

private fun Context.opens(link: String): Boolean = try {
    startActivity(Intent(Intent.ACTION_VIEW, link.toUri()))
    true
} catch (_: ActivityNotFoundException) {
    false
}

@Composable
internal fun OpenMapButton(station: StationSummary, isOnDark: Boolean, modifier: Modifier = Modifier) {
    val context = LocalContext.current
    val hint = stringResource(R.string.station_open_map_hint)
    val link = MapsLink.of(station.coordinate, station.name.resolved())
    JRButton(
        title = stringResource(R.string.station_open_map),
        icon = JRIcons.Map,
        kind = if (isOnDark) JRButtonKind.chipOnDark else JRButtonKind.chip,
        onClick = { link.open(context::opens) },
        modifier = modifier
            .testTag("station.openMap")
            .semantics { onClick(label = hint, action = null) }
    )
}
