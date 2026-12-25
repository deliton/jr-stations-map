package net.sakurabit.japanstationmap.feature.map

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.requiredWidth
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.wrapContentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.MapPlaceRecord
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.PlaneSize
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.design.InterchangeHub
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRPreview
import net.sakurabit.japanstationmap.core.design.JRTextScale
import net.sakurabit.japanstationmap.core.design.LargeTextFrame
import net.sakurabit.japanstationmap.core.design.LineSamples
import net.sakurabit.japanstationmap.core.design.LocalFontScale
import net.sakurabit.japanstationmap.core.design.LocalHoldsMotion
import net.sakurabit.japanstationmap.core.design.MapLayer
import net.sakurabit.japanstationmap.core.design.MapPin
import net.sakurabit.japanstationmap.core.design.MapPinSize
import net.sakurabit.japanstationmap.core.design.PreviewGround
import net.sakurabit.japanstationmap.core.design.PreviewPair
import net.sakurabit.japanstationmap.core.design.ShinkansenPulse
import net.sakurabit.japanstationmap.core.design.ShinkansenStop
import net.sakurabit.japanstationmap.core.design.ShinkansenStopLook
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.StationDot

object MapPreviews {
    private val sheets =
        listOf(
            station("Map · Station sheet", StationSheetState(MapSamples.selection)),
            station("Map · Nearest station sheet", MapSamples.nearest),
            station("Map · Nearest station sheet in Japanese", MapSamples.nearest),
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

    private val largeText =
        listOf(
            JRPreview("Large text · Map sheet") {
                LargeTextFrame { MapStationSheet(StationSheetState(MapSamples.selection), {}) }
            },
            screen("Large text · Area sheet", JRTextScale.ACCESSIBILITY_3) {
                MapAreaSheet(MapSamples.fact, {}, creditsOpen = true)
            },
            screen("Large text · Area sheet at the largest size", JRTextScale.ACCESSIBILITY_5) {
                MapAreaSheet(MapSamples.fact, {})
            },
            screen("Large text · Station sheet at the largest size", JRTextScale.ACCESSIBILITY_5) {
                MapStationSheet(MapSamples.nearest, {})
            }
        )

    val all: List<JRPreview> = sheets + marks + largeText + pair("Shinkansen · Line") { ShinkansenLine() }

    private val homeBar = 34.dp

    private fun screen(name: String, fontScale: Float, content: @Composable () -> Unit) = JRPreview(name) {
        CompositionLocalProvider(LocalFontScale provides fontScale, LocalHoldsMotion provides true) {
            Box(Modifier.size(375.dp, 812.dp).background(JRColor.MapBg.color), Alignment.BottomCenter) {
                PullableSheet(SheetRoom(780.dp, homeBar), SheetActions({}, {}), Modifier.padding(bottom = homeBar)) {
                    content()
                }
            }
        }
    }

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

@Composable
private fun ShinkansenLine() {
    val route = listOf(PlanePoint(-10.0, 100.0), PlanePoint(400.0, 48.0))
    val hub = PlanePoint(195.0, 74.0)
    val radius = MapSize.HUB / 2
    val hole = ShinkansenHole(PlaneBox(hub.x - radius, hub.y - radius, MapSize.HUB, MapSize.HUB), radius)
    val glow = JRColor.ShinkansenGlow.color
    val casing = JRColor.LineCasing.color
    Box(Modifier.size(375.dp, 170.dp).clipToBounds()) {
        Canvas(Modifier.fillMaxSize()) {
            val (from, to) = route.map { Offset(it.x.dp.toPx(), it.y.dp.toPx()) }
            for (light in ShinkansenLook.glow) {
                drawLine(glow.copy(alpha = light.opacity.toFloat()), from, to, light.width.dp.toPx())
            }
            drawLine(casing, from, to, LineWeight.close.expressCasing.dp.toPx())
            drawLine(silver(from.x, to.x), from, to, LineWeight.close.expressCore.dp.toPx())
        }
        ShinkansenWind(ShinkansenScene(listOf(route), listOf(hole)), { Affine.identity })
        Box(Modifier.offset(hub.x.dp, hub.y.dp).size(0.dp).wrapContentSize(unbounded = true)) {
            ShinkansenStop(ShinkansenStopLook(radius.dp)) { InterchangeHub(LineSamples.kyotoStation) }
        }
    }
}

private fun silver(from: Float, to: Float): Brush {
    val stops = listOf(0.0, ShinkansenSilver.TURN, 1.0).map { it.toFloat() to tone(it) }
    return Brush.horizontalGradient(*stops.toTypedArray(), startX = from, endX = to)
}

private fun tone(share: Double): Color = ShinkansenSilver.tone(share).let {
    Color(it.red.toFloat(), it.green.toFloat(), it.blue.toFloat(), it.alpha.toFloat())
}
