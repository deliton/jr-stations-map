package net.sakurabit.japanstationmap.feature.map

import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.semantics.clearAndSetSemantics
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LineKind
import net.sakurabit.japanstationmap.core.data.LineSummary
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.StationDetail
import net.sakurabit.japanstationmap.core.data.StationLine
import net.sakurabit.japanstationmap.core.data.StationSummary
import net.sakurabit.japanstationmap.core.data.TravelDistance
import net.sakurabit.japanstationmap.core.design.LocalFontScale
import net.sakurabit.japanstationmap.core.design.fontScale
import net.sakurabit.japanstationmap.core.location.StationTrip

object TallestSheet {
    private val lines = listOf("横須賀・総武快速線・湘南新宿・東北新幹線", "中央・総武線各駅停車・東海道・山陽新幹線")

    val state =
        StationSheetState(
            selection = MapSelection(station(), fact = null, hasPlaces = true),
            trip = StationTrip(TravelDistance.Meters(420.0), walkMinutes = 7),
            isNearest = true,
        )

    private fun station() =
        StationDetail(
            summary =
                StationSummary(
                    id = "tallest",
                    name = LocalizedText("京都鉄道博物館", "Railway Museum"),
                    reading = null,
                    coordinate = Coordinate(0.0, 0.0),
                    city = null,
                ),
            prefecture = null,
            opened = null,
            buildingYear = null,
            about = null,
            codes = emptyList(),
            operators = emptyList(),
            lines = lines.map { StationLine(line(it), code = null) },
            otherLines = emptyList(),
            photos = emptyList(),
        )

    private fun line(title: String): LineSummary {
        val name = LocalizedText(title, title)
        return LineSummary(title, name, "0072BC", LineKind.Shinkansen, name, name, name)
    }
}

@Composable
fun StationSheetReserve(modifier: Modifier = Modifier) {
    CompositionLocalProvider(LocalFontScale provides minOf(fontScale(), SheetFrame.LARGEST_KEPT_FREE)) {
        MapStationSheet(
            state = TallestSheet.state,
            onOpen = {},
            modifier = modifier.clearAndSetSemantics {}.drawWithContent {},
        )
    }
}
