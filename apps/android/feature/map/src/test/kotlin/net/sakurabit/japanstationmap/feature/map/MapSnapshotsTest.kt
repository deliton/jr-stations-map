package net.sakurabit.japanstationmap.feature.map

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.requiredWidth
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.github.takahirom.roborazzi.captureRoboImage
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.PlaneSize
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRTextScale
import net.sakurabit.japanstationmap.core.design.LocalDarkMode
import net.sakurabit.japanstationmap.core.design.LocalFontScale
import net.sakurabit.japanstationmap.core.design.LocalHoldsMotion
import net.sakurabit.japanstationmap.core.design.MapLayer
import net.sakurabit.japanstationmap.core.design.MapPin
import net.sakurabit.japanstationmap.core.design.MapPinSize
import net.sakurabit.japanstationmap.core.design.RailLine
import net.sakurabit.japanstationmap.core.design.ShinkansenPulse
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.StationDot
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [36], qualifiers = "w375dp-h1600dp-xxhdpi")
class MapSnapshotsTest {
    @Test
    fun stationSheet() = sheet("Map-Station-sheet") { MapStationSheet(StationSheetState(MapSamples.selection), {}) }

    @Test
    fun nearestStationSheet() = sheet("Map-Nearest-station-sheet") { MapStationSheet(MapSamples.nearest, {}) }

    @Test
    @Config(qualifiers = "+ja")
    fun nearestStationSheetInJapanese() =
        sheet("Map-Nearest-station-sheet-in-Japanese") { MapStationSheet(MapSamples.nearest, {}) }

    @Test
    fun longName() =
        sheet("Map-Station-sheet-with-a-long-name") {
            MapStationSheet(StationSheetState(MapSamples.longName, MapSamples.trip), {})
        }

    @Test
    fun manyLines() =
        sheet("Map-Station-sheet-with-many-lines") { MapStationSheet(StationSheetState(MapSamples.manyLines), {}) }

    @Test
    fun heightKeptFree() =
        sheet("Map-Station-sheet-at-the-height-kept-free") { MapStationSheet(TallestSheet.state, {}) }

    @Test
    fun largeText() =
        sheet("Map-Station-sheet-in-large-text") {
            CompositionLocalProvider(LocalFontScale provides JRTextScale.ACCESSIBILITY_3) {
                MapStationSheet(MapSamples.nearest, {})
            }
        }

    @Test
    fun pulledUp() = sheet("Map-Station-sheet-pulled-up", top = 160.dp) { Pulled(120.0) }

    @Test
    fun turningIntoTheStation() =
        sheet("Map-Station-sheet-turning-into-the-station", top = 320.dp) { Pulled(280.0) }

    @Test
    fun areaSheet() = sheet("Map-Area-sheet") { MapAreaSheet(MapSamples.fact, {}) }

    @Test
    fun areaSheetWithCredits() =
        sheet("Map-Area-sheet-credits-open") { MapAreaSheet(MapSamples.fact, {}, creditsOpen = true) }

    @Test
    fun areaChip() =
        pair("Map-Area-chip", inset = Space.pt16) {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                AreaChip(AreaChipState(StationSample.town.name, isOn = false), {})
                AreaChip(AreaChipState(StationSample.town.name, isOn = true), {})
            }
        }

    @Test
    fun controls() =
        pair("Map-Controls") {
            MapControls(
                layers = MapLayer.entries.toSet(),
                onLayer = { _, _ -> },
                area = AreaChipState(StationSample.town.name, isOn = false),
                onArea = {},
                modifier = Modifier.requiredWidth(393.dp),
            )
        }

    @Test
    fun placePins() =
        pair("Map-Place-pins", inset = Space.pt16) {
            Row {
                for (place in MapSamples.places) {
                    Box(Modifier.size(MapPinLayout.PIN_WIDTH.dp, MapPinLayout.PIN_HEIGHT.dp), Alignment.BottomCenter) {
                        MapPin(place.pinned(), if (place.isLandmark) MapPinSize.large else MapPinSize.small)
                    }
                }
            }
        }

    @Test
    fun selectedStationPin() =
        pair("Map-Selected-station-pin", inset = Space.pt16) {
            Row(
                horizontalArrangement = Arrangement.spacedBy(Space.pt28),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Box(Modifier.size(MapSize.HIT.dp), Alignment.Center) { StationDot(JRColor.LineKyoto.color) }
                for (count in listOf(1, 3, 5)) {
                    val hub = MapSamples.hub(count)
                    Box(Modifier.size(MapSize.HUB.dp, HubBox.HEIGHT.dp), Alignment.Center) {
                        if (hub.station.isShinkansenStop) {
                            ShinkansenPulse(
                                radius = (MapSize.HUB / 2).dp,
                                modifier = Modifier.offset(y = -HubBox.LIFT.dp).requiredSize((MapSize.HUB + 8).dp),
                            )
                        }
                        StationHub(hub, Modifier.size(MapSize.HUB.dp, HubBox.HEIGHT.dp))
                    }
                }
            }
        }

    @Test
    fun calloutAtTheEdges() =
        pair("Map-Place-callout-at-the-edges") {
            Column {
                for ((x, y) in listOf(34.0 to 180.0, 340.0 to 180.0, 187.0 to 60.0, 34.0 to 60.0)) {
                    CalloutRow(PlanePoint(x, y))
                }
            }
        }

    @Composable
    private fun CalloutRow(tip: PlanePoint) {
        val size = PlaneSize(375.0, 200.0)
        val box = MapPinLayout.box(tip)
        Box(Modifier.size(size.width.dp, size.height.dp)) {
            Box(
                Modifier.offset(box.left.dp, box.top.dp).size(box.width.dp, box.height.dp),
                contentAlignment = Alignment.BottomCenter,
            ) {
                MapPin(MapSamples.toji.pinned(), MapPinSize.large)
            }
            CalloutSpot.at(tip, size)?.let { MapPlaceCallout(MapSamples.toji, it, {}) }
        }
    }

    @Composable
    private fun Pulled(travel: Double) {
        PullableSheet(SheetRoom(700.dp), SheetActions({}, {}), pull = SheetPull(travel)) {
            MapStationSheet(StationSheetState(MapSamples.nearby, MapSamples.trip), {})
        }
    }

    private fun sheet(
        name: String,
        top: Dp = Space.pt40,
        content: @Composable () -> Unit,
    ) = pair(name) { Box(Modifier.padding(top = top)) { content() } }

    private fun pair(
        name: String,
        inset: Dp = 0.dp,
        content: @Composable () -> Unit,
    ) = captureRoboImage("src/test/snapshots/$name.png") {
        CompositionLocalProvider(LocalHoldsMotion provides true) {
            Column(Modifier.width(375.dp)) {
                for (isDark in listOf(false, true)) {
                    CompositionLocalProvider(LocalDarkMode provides isDark) {
                        Box(Modifier.fillMaxWidth().background(JRColor.MapBg.color).padding(inset)) { content() }
                    }
                }
            }
        }
    }
}
