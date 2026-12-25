package net.sakurabit.japanstationmap.feature.map

import kotlinx.coroutines.test.runTest
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LineDetail
import net.sakurabit.japanstationmap.core.data.LineKind
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.StationArea
import net.sakurabit.japanstationmap.core.design.LineColor
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos

class LineLookTest {
    private val near = checkNotNull(LineWave.fitting(LineDetail.Near))

    private fun tint(hex: String?): Tint = LineColor.rgb(hex).let { Tint(it.red, it.green, it.blue) }

    private fun distance(
        color: Tint,
        hex: String,
    ): Double = color.channels.zip(tint(hex).channels) { first, second -> abs(first - second) }.max()

    @Test
    fun linesGetThinnerAsTheMapZoomsOut() {
        val latitude = MapFixtures.kyotoCentre.latitude
        val world = 360 * METERS_PER_DEGREE * cos(latitude * PI / 180) / 1000
        val lines =
            mapOf(400.0 to 10.0, 60.0 to 10.0, 24.0 to 8.0, 13.0 to 6.5, 3.0 to 3.5, 0.1 to 3.5, 0.0 to 3.5)
        for ((pointsPerKilometer, line) in lines) {
            assertEquals("$pointsPerKilometer", line, LineWeight.at(pointsPerKilometer * world, latitude).line, 0.0)
        }
    }

    @Test
    fun theCasingAndTheDotFollowTheLine() {
        assertNear(15.0, LineWeight.close.casing)
        assertNear(23.0, LineWeight.close.dot)
        assertTrue(LineWeight.close.hasCasing)
        val far = LineWeight(LineWeight.THINNEST)
        assertFalse(far.hasCasing)
        assertNear(13.8, far.dot)
        assertNear(4.5, far.lane)
        assertNear(9.0, LineWeight.close.linkEdge)
        assertNear(4.5, LineWeight.close.linkCore)
    }

    @Test
    fun theShinkansenThinsOnlyFarOut() {
        assertNear(4.0, LineWeight.close.expressCore)
        assertNear(9.0, LineWeight.close.expressCasing)
        assertNear(4.0, LineWeight.opening.expressCore)
        assertNear(3.0, LineWeight(LineWeight.THINNEST).expressCore)
    }

    @Test
    fun theTintsComeCloseToTheOnesInTheDesign() {
        val tints =
            listOf(
                Triple("1E88FF", "3AA8FF", "1457E0"),
                Triple("B04ADB", "C964F0", "7B2CC9"),
                Triple("E8452C", "FF7A3D", "D3222E"),
            )
        for ((base, light, dark) in tints) {
            val tint = LineTint.of(tint(base))
            assertTrue(distance(tint.light, light) < 0.06)
            assertTrue(distance(tint.dark, dark) < 0.06)
        }
    }

    @Test
    fun everyLineColourGivesALighterAndADarkerEnd() {
        for (hex in listOf("FFD700", "878DDC", "000000", "FFFFFF", "808080", null)) {
            val tint = LineTint.of(tint(hex))
            for (color in listOf(tint.light, tint.dark)) {
                assertTrue(color.channels.min() >= 0 && color.channels.max() <= 1)
            }
            assertTrue(tint.light.channels.max() >= tint.dark.channels.max())
            assertTrue(tint.color(0.0) != tint.color(1.0) || hex == "000000")
        }
    }

    @Test
    fun aHueTurnsTheShortWayAndNoFurtherThanItsTarget() {
        assertNear(-3.0, LineTint.turn(8.0, listOf(240.0), 11.0))
        assertNear(240.0, LineTint.turn(230.0, listOf(240.0), 11.0))
        assertNear(288.0, LineTint.turn(282.0, listOf(60.0, 180.0, 300.0), 6.0))
    }

    @Test
    fun aLineIsLightAtKyotoAndDarkSixKilometresAway() {
        val kyoto = LineWave.lightest
        assertNear(0.0, near.share(kyoto), 0.001)
        assertNear(1.0, near.share(kyoto + PlanePoint(6.0, 0.0)), 0.001)
        assertNear(1.0, near.share(kyoto + PlanePoint(0.0, -6.0)), 0.001)
        assertNear(0.0, near.share(kyoto + PlanePoint(12.0, 0.0)), 0.001)
        assertNull(LineWave.fitting(LineDetail.Overview))
    }

    private val track = listOf(Coordinate(34.98, 135.70), Coordinate(34.99, 135.80), Coordinate(35.06, 135.86))

    @Test
    fun twoPiecesOfALineMeetInTheSameColour() {
        val tint = LineTint.of(tint("1E88FF"))
        val first = near.shades(track.take(2), tint::color)
        val second = near.shades(track.drop(1), tint::color)
        assertEquals(0.0, first.first().location, 0.0)
        assertEquals(1.0, first.last().location, 0.0)
        assertTrue(first.size > 2)
        assertEquals(first.last().color, second.first().color)
        assertEquals(first.map { it.location }.sorted(), first.map { it.location })
        assertTrue(near.shades(listOf(track[0], track[0]), tint::color).isEmpty())
        assertTrue(near.shades(track.take(1), tint::color).isEmpty())
    }

    @Test
    fun aShadedTrackIsDrawnInPiecesThatTouchAndKeepEveryBend() {
        val shades = near.shades(track, LineTint.of(tint("1E88FF"))::color)
        val pieces = ShadedTrack.pieces(track, shades, tint(null))
        assertEquals((shades.size - 1) * ShadedTrack.FINENESS, pieces.size)
        assertEquals(track.first(), pieces.first().track.first())
        assertNear(track.last().latitude, pieces.last().track.last().latitude, 1e-9)
        for ((before, after) in pieces.zipWithNext()) {
            assertEquals(before.track.last(), after.track.first())
        }
        assertTrue(pieces.any { track[1] in it.track })
        assertNotEquals(pieces.first().color, pieces[pieces.size / 2].color)
        assertEquals(listOf(ShadedPiece(tint(null), track)), ShadedTrack.pieces(track, emptyList(), tint(null)))
    }

    @Test
    fun aColourIsWrittenAsTheMapReadsIt() {
        assertEquals("#1e88ff", tint("1E88FF").css)
        assertEquals("#0b1220", ShinkansenSilver.casing.css)
    }

    @Test
    fun everyLineIsShadedAndOnlyUpClose() =
        runTest {
            val japan = StationArea(MapFixtures.japan)
            for (detail in listOf(LineDetail.Near, LineDetail.Close)) {
                val lines = MapFixtures.database.linePaths(detail, japan).map { LinePaint.shaded(it, detail) }
                assertTrue(lines.any { it.isExpress })
                assertTrue(lines.all { it.shades.isNotEmpty() })
            }
            val far =
                MapFixtures.database
                    .linePaths(LineDetail.Overview, japan)
                    .map { LinePaint.shaded(it, LineDetail.Overview) }
            assertTrue(far.all { it.shades.isEmpty() && it.pieces.size == 1 })
            assertTrue(far.filter { it.path.kind == LineKind.Conventional }.isNotEmpty())
        }
}
