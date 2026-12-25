package net.sakurabit.japanstationmap.feature.map

import kotlinx.coroutines.test.runTest
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.MapRegion
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.StationArea
import net.sakurabit.japanstationmap.core.data.StationDensity
import net.sakurabit.japanstationmap.core.data.StationLanguage
import net.sakurabit.japanstationmap.core.design.RailLine
import net.sakurabit.japanstationmap.core.design.TagSide
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.PI
import kotlin.math.cos

class StationMapModelTest {
    private val model = MapFixtures.model()
    private val kyoto = MapFixtures.hub(lines = listOf(RailLine.of(LocalizedText("東海道新幹線", "Shinkansen"), hex = null, isShinkansen = true)))
    private val ids get() = model.stations.map { it.id }.toSet()
    private val lineIds get() = model.lines.map { it.id }.toSet()

    @Test
    fun modelWithoutDataSaysSoAndIgnoresMoves() =
        runTest {
            val empty = StationMapModel(null, StationLanguage.English)
            empty.show(StationMapDefaults.start)
            assertEquals(MapStatus.Missing, empty.status)
            assertTrue(empty.stations.isEmpty())
        }

    @Test
    fun unreadableDataShowsAnError() =
        runTest {
            val broken = StationMapModel(BrokenMapStore, StationLanguage.English)
            assertEquals(MapStatus.Loading, broken.status)
            broken.show(StationMapDefaults.start)
            assertEquals(MapStatus.Unreadable, broken.status)
            assertTrue(broken.stations.isEmpty() && broken.lines.isEmpty())
        }

    @Test
    fun bundledModelShowsTheStationsAroundKyoto() =
        runTest {
            model.show(StationMapDefaults.start)
            assertTrue(MapFixtures.KYOTO in ids)
            val status = model.status as MapStatus.Part
            assertTrue(status.shown in 6 until status.total)
        }

    @Test
    fun aCloseViewShowsEveryStation() =
        runTest {
            model.show(MapFixtures.region(0.05))
            assertTrue((model.status as MapStatus.Stations).total > 3)
        }

    @Test
    fun zoomingOutThinsTheStationsBeforeTheGestureEnds() =
        runTest {
            model.show(MapFixtures.region(0.2))
            val near = ids
            model.thin(MapFixtures.region(0.25))
            assertEquals(near, ids)
            model.thin(MapFixtures.region(0.8))
            val far = ids
            assertTrue(far.isNotEmpty() && far.size < near.size && near.containsAll(far))
            model.thin(MapFixtures.region(0.2))
            assertEquals(far, ids)
        }

    @Test
    fun aKeptStationStaysOnTheMapHoweverFarOut() =
        runTest {
            model.show(MapFixtures.japan)
            assertFalse("Q800953" in ids)
            val pins = model.pins(setOf("Q800953", "Q283196"))
            assertEquals("Q800953", pins.last().id)
            assertEquals(model.stations.size, model.pins(emptySet()).size)
            assertTrue("Q283196" in ids)
            assertFalse(model.pins(setOf("Q800953")).any { it.id == "Q283196" })
        }

    @Test
    fun theShinkansenTagsNeverCrowdTheMap() =
        runTest {
            for (span in listOf(0.2, 1.0, 4.0, 22.0)) {
                val region = MapFixtures.region(span)
                model.show(region)
                val marks = model.marks(setOf(kyoto.id), kyoto)
                val tagged = marks.stations.filter { it.id in marks.tagged }
                assertTrue(tagged.any { it.id == kyoto.id })
                assertTrue(tagged.all { it.isShinkansenStop })
                assertEquals(marks.tags.size, tagged.size)
                for (station in tagged) {
                    val others = tagged.filter { it.id != station.id }
                    assertTrue(
                        StationMapModel.isClear(station, others, StationMapModel.levelScale(region), 90.0),
                    )
                }
            }
        }

    @Test
    fun everyMarkOnTheMapCoversTheLight() =
        runTest {
            model.show(MapFixtures.region(0.05))
            val place = MapFixtures.place("a", "temple", Coordinate(34.98, 135.75))
            val marks = model.marks(emptySet(), kyoto, listOf(place), place.coordinate)
            assertEquals(marks.stations.size + 1 + marks.tags.size + 2, marks.covers.size)
            val tag = marks.tags.first { it.place == marks.hub?.place }
            assertNear(-14 - HubBox.LIFT, tag.box.bottom)
            assertNull(tag.placed { null })
        }

    @Test
    fun linksAreShownOnlyUpCloseAndLeaveWhileZoomingOut() =
        runTest {
            model.show(MapFixtures.region(0.05))
            val hub = model.links(emptySet()).first { it.id == MapFixtures.KYOTO }
            assertTrue(hub.link.size > 2)
            assertTrue(hub.link.all { hub.place.meters(it) < 100 })
            model.follow(MapFixtures.region(0.19))
            assertTrue(model.links(emptySet()).all { it.id in ids })
            assertTrue(model.links(setOf(MapFixtures.KYOTO)).any { it.id == MapFixtures.KYOTO })
            model.follow(MapFixtures.region(0.8))
            assertTrue(model.links(setOf(MapFixtures.KYOTO)).isEmpty())
        }

    @Test
    fun theMeasuredScaleWinsOverTheSpanOfATurnedMap() =
        runTest {
            val level = MapFixtures.region(0.2)
            model.show(level)
            val shown = ids
            val turned = MapFixtures.region(0.4)
            val scale = StationMapModel.levelScale(level)
            model.thin(turned, scale)
            assertEquals(shown, ids)
            model.show(turned, scale)
            assertTrue(ids.containsAll(shown))
            model.show(turned)
            assertFalse(ids.containsAll(shown))
        }

    @Test
    fun statusSaysHowManyStationsAreShown() {
        assertEquals(MapStatus.Empty, MapStatus.describe(0, 0))
        assertEquals(MapStatus.Stations(1), MapStatus.describe(1, 1))
        assertEquals(MapStatus.Part(47, 262), MapStatus.describe(47, 262))
        assertEquals(MapStatus.Part(0, 2), MapStatus.describe(0, 2))
    }

    @Test
    fun placesShowAtTheSameZoomAsStations() {
        val shown = listOf(MapStatus.Empty, MapStatus.Stations(3), MapStatus.Part(9, 300))
        val hidden = listOf(MapStatus.Part(9, 301), MapStatus.Missing, MapStatus.Loading, MapStatus.Unreadable)
        assertTrue(shown.all { it.showsPlaces })
        assertTrue(hidden.none { it.showsPlaces })
    }

    @Test
    fun modelShowsOnlyTheLinesInView() =
        runTest {
            val area = StationArea(StationMapDefaults.start).widened(2 * StationMapDefaults.MARGIN)
            model.show(StationMapDefaults.start)
            val near = lineIds
            assertTrue(model.lines.any { it.path.lineId == "Q1195820-jr-west" })
            assertTrue(model.lines.all { line -> line.path.coordinates.any { it in area } })
            model.show(StationMapDefaults.start)
            assertEquals(near, lineIds)
            model.show(MapFixtures.region(0.5))
            val close = lineIds
            assertTrue(near.intersect(close).isEmpty())
            model.show(MapFixtures.japan)
            assertTrue(model.lines.size > close.size)
            assertTrue(close.intersect(lineIds).isEmpty())
        }

    private val tokyo = Coordinate(35.6868, 139.7699)

    private fun around(span: Double) = MapRegion(tokyo, span, span)

    @Test
    fun linesOnOneTrackMoveApartAgainAfterAZoom() =
        runTest {
            model.show(around(0.04))
            val before = lineIds
            model.show(around(0.01))
            assertFalse(before.containsAll(lineIds))
            assertTrue(before.intersect(lineIds).isNotEmpty())
        }

    @Test
    fun lanesFollowTheFingersDuringAPinch() =
        runTest {
            model.show(around(0.04))
            val wide = lineIds
            model.follow(around(0.041))
            assertEquals(wide, lineIds)
            model.follow(around(0.01))
            val pinched = lineIds
            model.show(around(0.01))
            assertTrue(pinched.containsAll(lineIds))
            assertFalse(wide.containsAll(lineIds))
        }

    @Test
    fun aTurnedMapKeepsTheLanesOfItsRealScale() =
        runTest {
            model.show(around(0.04))
            val level = lineIds
            model.show(around(0.08), StationMapModel.levelScale(around(0.04)))
            assertTrue(lineIds.containsAll(level))
            model.show(around(0.08))
            assertFalse(lineIds.containsAll(level))
        }

    @Test
    fun theNameMovesAboveTheHubWhenAStationWouldCoverIt() =
        runTest {
            for ((scale, isCrowded) in mapOf(626_000.0 to true, 1_600_000.0 to false, 3_000_000.0 to false)) {
                model.show(StationMapDefaults.start, scale)
                assertTrue(kyoto.id in ids)
                assertEquals("$scale", isCrowded, model.crowdsLabel(kyoto, setOf(kyoto.id)))
                val marks = model.marks(setOf(kyoto.id), kyoto)
                assertEquals(isCrowded, marks.hubSpace.raisedLabel != null)
            }
            assertFalse(model.crowdsLabel(null, emptySet()))
            assertTrue(HubBox.label(above = true).bottom < HubBox.label(above = false).top)
            val tag = TagLayout.box(isHub = true, dot = 0.0, side = TagSide.Right)
            assertTrue(HubBox.label(kyoto, above = true).bottom < tag.top)
            assertNear(-HubBox.TOP, HubBox.label(MapFixtures.hub(), above = true).bottom)
        }

    private suspend fun ginza(scale: Double) =
        model.show(MapRegion(Coordinate(35.671, 139.761), 0.05, 0.05), scale)

    private fun way(scale: Double): Pair<Coordinate, PlanePoint> {
        val pins = model.pins(setOf(MapFixtures.SHIMBASHI, MapFixtures.YURAKUCHO))
        val shimbashi = pins.first { it.id == MapFixtures.SHIMBASHI }.place
        val yurakucho = pins.first { it.id == MapFixtures.YURAKUCHO }.place
        return shimbashi to (StationDensity.position(yurakucho) - StationDensity.position(shimbashi)) * scale
    }

    @Test
    fun aTouchWithinReachOfTwoStationsChoosesTheNearer() =
        runTest {
            ginza(1_100_000.0)
            val both = setOf(MapFixtures.SHIMBASHI, MapFixtures.YURAKUCHO)
            val (shimbashi, way) = way(1_100_000.0)
            assertEquals(MapFixtures.SHIMBASHI, model.station(way * 0.45, shimbashi, both)?.id)
            assertEquals(MapFixtures.YURAKUCHO, model.station(way * 0.55, shimbashi, both)?.id)
        }

    @Test
    fun aTouchChoosesTheStationNearestToIt() =
        runTest {
            ginza(1_750_000.0)
            val (shimbashi, way) = way(1_750_000.0)
            val found = { at: PlanePoint -> model.station(at, shimbashi, emptySet())?.id }
            assertEquals(MapFixtures.YURAKUCHO, found(way))
            assertEquals(MapFixtures.SHIMBASHI, found(PlanePoint(0.0, 0.0)))
            assertNull(found(way + PlanePoint(35.0, 15.0)))
            assertEquals(MapFixtures.YURAKUCHO, found(way - PlanePoint(20.0, 20.0)))
            model.heading = 90.0
            assertEquals(MapFixtures.YURAKUCHO, found(PlanePoint(way.y, -way.x)))
            assertNotEquals(MapFixtures.YURAKUCHO, found(way))
        }

    @Test
    fun theNameLeavesThePositionDotFree() =
        runTest {
            val scale = 3_000_000.0
            model.show(MapRegion(Coordinate(35.6745, 139.7628), 0.05, 0.05), scale)
            val station = model.stations.first { it.id == MapFixtures.YURAKUCHO }
            val hub = MapFixtures.hub(station.id, station.place)
            for ((south, isAbove) in mapOf(38 to true, 58 to true, 90 to false, -20 to false)) {
                val tall = 360 * cos(station.place.latitude * PI / 180) / scale
                val user = station.place.copy(latitude = station.place.latitude - south * tall)
                assertFalse(model.crowdsLabel(hub, emptySet()))
                assertEquals("$south", isAbove, model.crowdsLabel(hub, emptySet(), user))
                assertEquals(isAbove, model.marks(emptySet(), hub, user = user).labelIsAbove)
            }
        }

    @Test
    fun noTwoStationsOnScreenAreCloserThanTheSpacing() =
        runTest {
            val ranked = MapFixtures.database.stations(StationLanguage.Japanese)
            for (span in listOf(20.0, 5.0, 1.6, 0.8, 0.4, 0.2, 0.1)) {
                val scale = StationMapModel.levelScale(MapFixtures.region(span))
                val shown = StationMapModel.spaced(ranked, scale).map { StationDensity.position(it.place) * scale }
                val sorted = shown.sortedBy { it.x }
                assertTrue(sorted.isNotEmpty())
                for ((index, point) in sorted.withIndex()) {
                    val close = sorted.drop(index + 1).takeWhile { it.x - point.x < StationDensity.SPACING }
                    assertTrue(close.all { (it - point).length >= StationDensity.SPACING - 1e-6 })
                }
            }
        }
}
