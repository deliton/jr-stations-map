package net.sakurabit.japanstationmap.feature.map

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.requiredWidth
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.MapPlaceRecord
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.PlaneSize
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRPreview
import net.sakurabit.japanstationmap.core.design.JRTextScale
import net.sakurabit.japanstationmap.core.design.Japanese
import net.sakurabit.japanstationmap.core.design.LocalFontScale
import net.sakurabit.japanstationmap.core.design.MapLayer
import net.sakurabit.japanstationmap.core.design.MapPin
import net.sakurabit.japanstationmap.core.design.MapPinSize
import net.sakurabit.japanstationmap.core.design.PreviewGround
import net.sakurabit.japanstationmap.core.design.PreviewPair
import net.sakurabit.japanstationmap.core.design.ShinkansenPulse
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.StationDot

object MapPreviews {
    private val sheets =
        listOf(
            station("Map · Station sheet", StationSheetState(MapSamples.selection)),
            station("Map · Nearest station sheet", MapSamples.nearest),
            sheet("Map · Nearest station sheet in Japanese") {
                Japanese { MapStationSheet(MapSamples.nearest, {}) }
            },
            station("Map · Station sheet with a long name", StationSheetState(MapSamples.longName, MapSamples.trip)),
            station("Map · Station sheet with many lines", StationSheetState(MapSamples.manyLines)),
            station("Map · Station sheet at the height kept free", TallestSheet.state),
            sheet("Map · Station sheet in large text") {
                CompositionLocalProvider(LocalFontScale provides JRTextScale.ACCESSIBILITY_3) {
                    MapStationSheet(MapSamples.nearest, {})
                }
            },
            sheet("Map · Station sheet pulled up", top = 160.dp) { Pulled(120.0) },
            sheet("Map · Station sheet turning into the station", top = 320.dp) { Pulled(280.0) },
            sheet("Map · Area sheet") { MapAreaSheet(MapSamples.fact, {}) },
            sheet("Map · Area sheet, credits open") { MapAreaSheet(MapSamples.fact, {}, creditsOpen = true) }
        )

    private val marks =
        listOf(
            pair("Map · Area chip", Space.pt16) {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    AreaChip(AreaChipState(StationSample.town.name, isOn = false), {})
                    AreaChip(AreaChipState(StationSample.town.name, isOn = true), {})
                }
            },
            pair("Map · Controls") { Controls() },
            pair("Map · Place pins", Space.pt16) {
                Row { for (place in MapSamples.places) Pin(place.isLandmark, place) }
            },
            pair("Map · Selected station pin", Space.pt16) { SelectedPins() },
            pair("Map · Place callout at the edges") {
                Column {
                    for ((x, y) in listOf(34.0 to 180.0, 340.0 to 180.0, 187.0 to 60.0, 34.0 to 60.0)) {
                        CalloutRow(PlanePoint(x, y))
                    }
                }
            }
        )

    val all: List<JRPreview> = sheets + marks

    private fun station(name: String, state: StationSheetState) = sheet(name) { MapStationSheet(state, {}) }

    private fun sheet(name: String, top: Dp = Space.pt40, content: @Composable () -> Unit) =
        pair(name) { Box(Modifier.padding(top = top)) { content() } }

    private fun pair(name: String, inset: Dp = 0.dp, content: @Composable () -> Unit) =
        JRPreview(name) { PreviewPair(ground = PreviewGround.Map, inset = inset, content = content) }
}

@Composable
private fun Pulled(travel: Double) {
    PullableSheet(SheetRoom(700.dp), SheetActions({}, {}), pull = SheetPull(travel)) {
        MapStationSheet(StationSheetState(MapSamples.nearby, MapSamples.trip), {})
    }
}

@Composable
private fun Controls() {
    MapControls(
        layers = MapLayer.entries.toSet(),
        onLayer = { _, _ -> },
        area = AreaChipState(StationSample.town.name, isOn = false),
        onArea = {},
        modifier = Modifier.requiredWidth(393.dp)
    )
}

@Composable
private fun Pin(isLarge: Boolean, place: MapPlaceRecord) {
    Box(Modifier.size(MapPinLayout.PIN_WIDTH.dp, MapPinLayout.PIN_HEIGHT.dp), Alignment.BottomCenter) {
        MapPin(place.pinned(), if (isLarge) MapPinSize.large else MapPinSize.small)
    }
}

@Composable
private fun SelectedPins() {
    Row(
        horizontalArrangement = Arrangement.spacedBy(Space.pt28),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Box(Modifier.size(MapSize.HIT.dp), Alignment.Center) { StationDot(JRColor.LineKyoto.color) }
        for (hub in listOf(1, 3, 5).map(MapSamples::hub)) {
            Box(Modifier.size(MapSize.HUB.dp, HubBox.HEIGHT.dp), Alignment.Center) {
                if (hub.station.isShinkansenStop) {
                    ShinkansenPulse(
                        radius = (MapSize.HUB / 2).dp,
                        modifier = Modifier.offset(y = -HubBox.LIFT.dp).requiredSize((MapSize.HUB + 8).dp)
                    )
                }
                StationHub(hub, Modifier.size(MapSize.HUB.dp, HubBox.HEIGHT.dp))
            }
        }
    }
}

@Composable
private fun CalloutRow(tip: PlanePoint) {
    val size = PlaneSize(375.0, 200.0)
    val box = MapPinLayout.box(tip)
    Box(Modifier.size(size.width.dp, size.height.dp)) {
        Box(Modifier.offset(box.left.dp, box.top.dp)) { Pin(isLarge = true, MapSamples.toji) }
        CalloutSpot.at(tip, size)?.let { MapPlaceCallout(MapSamples.toji, it, {}) }
    }
}
