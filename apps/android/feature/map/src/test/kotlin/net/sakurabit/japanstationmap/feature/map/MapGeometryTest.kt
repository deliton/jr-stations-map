package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.MapRegion
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.PlaneSize
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.PI

class MapGeometryTest {
    private val kyoto = MapFixtures.kyotoCentre
    private val north = Coordinate(34.9958, 135.7588)
    private val east = Coordinate(34.9858, 135.7708)
    private val screen = PlaneSize(393.0, 852.0)

    @Test
    fun theCentreIsTheOriginAndNorthIsUp() {
        val flat = FlatMap(MapSight(kyoto, 2_600_000.0))
        assertNear(0.0, flat.place(kyoto).x)
        assertNear(0.0, flat.place(kyoto).y)
        assertTrue(flat.place(north).y < -10)
        assertTrue(flat.place(east).x > 10)
    }

    @Test
    fun aMapTurnedToTheEastHasEastUp() {
        val flat = FlatMap(MapSight(kyoto, 2_600_000.0, heading = 90.0))
        assertTrue(flat.place(east).y < -10)
        assertNear(0.0, flat.place(east).x)
    }

    @Test
    fun aPointOnTheScreenIsTheSamePlaceBothWays() {
        for (heading in listOf(0.0, 40.0, 200.0)) {
            val flat = FlatMap(MapSight(kyoto, 2_600_000.0, heading))
            val back = flat.coordinate(flat.place(north))
            assertNear(north.latitude, back.latitude, 1e-9)
            assertNear(north.longitude, back.longitude, 1e-9)
        }
    }

    @Test
    fun aRegionFitsTheScreenWhole() {
        val wide = MapSight.showing(MapFixtures.region(0.14), screen)
        assertNear(393 * 360 / 0.14, wide.scale, 1.0)
        val shown = wide.region(screen)
        assertNear(0.14, shown.longitudeSpan, 1e-9)
        assertTrue(shown.latitudeSpan > 0.14)
        val tall = MapSight.showing(MapRegion(kyoto, 0.5, 0.01), screen).region(screen)
        assertNear(0.5, tall.latitudeSpan, 1e-3)
        assertTrue(tall.longitudeSpan > 0.01)
    }

    @Test
    fun aTurnedMapShowsTheBoxAroundTheScreen() {
        val level = MapSight(kyoto, 1_000_000.0).region(screen)
        val turned = MapSight(kyoto, 1_000_000.0, heading = 90.0).region(screen)
        assertNear(852.0 / 393, turned.longitudeSpan / level.longitudeSpan, 1e-6)
        assertTrue(turned.latitudeSpan < level.latitudeSpan)
    }

    @Test
    fun theFrameHoldsBothPointsAndTheUncertainty() {
        val person = Coordinate(35.5, 135.0)
        val region = MapFraming.region(person, Coordinate(35.0, 135.1), 0.0)
        assertTrue(region.latitudeSpan / 2 > 0.5)
        assertTrue(region.longitudeSpan / 2 > 0.1)
        assertTrue(MapFraming.region(person, person, 11_132.0).latitudeSpan / 2 > 0.1)
    }

    @Test
    fun theFramePutsAPlaceWhereTheMapShowsIt() {
        for (angle in listOf(0.0, 0.7, PI)) {
            val map = SampleMap(angle = angle)
            val frame = checkNotNull(map.frame)
            for (point in listOf(PlanePoint(10.0, 20.0), PlanePoint(380.0, 790.0))) {
                assertNear(0.0, ShinkansenRoute.distance(frame.point(map.place(point)), point))
            }
            assertNear(1.0, frame.scale / (map.pointsPerUnit * MapFrame.WORLD), 0.001)
        }
    }

    @Test
    fun aMapThatCannotSayWhereItIsHasNoFrame() {
        assertNull(MapFrame.around(PlanePoint(0.0, 0.0)) { null })
        assertNull(MapFrame.around(PlanePoint(0.0, 0.0)) { Coordinate(35.0, 135.0) })
    }

    @Test
    fun anAffineAndItsInverseLeaveAPointWhereItWas() {
        val turn = Affine.scaling(3.0).then(Affine.turning(0.4)).then(Affine.moving(PlanePoint(5.0, -2.0)))
        val point = PlanePoint(12.0, 7.0)
        val back = turn.inverted().apply(turn.apply(point))
        assertNear(point.x, back.x, 1e-9)
        assertNear(point.y, back.y, 1e-9)
        assertEquals(Affine.identity, Affine.scaling(1.0))
    }
}

data class SampleMap(
    val center: PlanePoint = PlanePoint(878_000.0, 397_000.0),
    val pointsPerUnit: Double = 10.0,
    val angle: Double = 0.0,
) {
    private val toWorld: Affine =
        Affine
            .moving(PlanePoint(-196.0, -400.0))
            .then(Affine.turning(angle))
            .then(Affine.scaling(1 / pointsPerUnit))
            .then(Affine.moving(center))

    fun place(point: PlanePoint): Coordinate = MapFrame.place(toWorld.apply(point))

    val frame: MapFrame? get() = MapFrame.around(PlanePoint(196.0, 400.0), ::place)
}
