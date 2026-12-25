package net.sakurabit.japanstationmap.feature.station

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LineSample
import net.sakurabit.japanstationmap.core.data.LineTrace
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.PlaneSize
import net.sakurabit.japanstationmap.core.data.StationSummary
import net.sakurabit.japanstationmap.core.data.TraceFrame
import net.sakurabit.japanstationmap.core.data.TracePlanner
import net.sakurabit.japanstationmap.core.data.TraceRun
import net.sakurabit.japanstationmap.core.design.LineColor
import net.sakurabit.japanstationmap.core.design.SRGB
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.abs
import kotlin.math.cos

private fun points(vararg pairs: Pair<Double, Double>): List<PlanePoint> =
    pairs.map { PlanePoint(it.first, it.second) }

class TraceCurveTest {
    @Test
    fun simplifyingKeepsCornersAndDropsTheRest() {
        val corners = points(0.0 to 0.0, 10.0 to 0.1, 20.0 to 0.0, 20.0 to 20.0)
        assertEquals(listOf(corners[0], corners[2], corners[3]), TraceCurve.simplified(corners, 0.5))
        assertEquals(corners.take(2), TraceCurve.simplified(corners.take(2), 0.5))
        val closed = points(0.0 to 0.0, 10.0 to 0.0, 0.0 to 0.0)
        assertEquals(closed, TraceCurve.simplified(closed, 0.5))
    }

    @Test
    fun pointsOnTopOfEachOtherAreMerged() {
        val points = points(0.0 to 0.0, 0.1 to 0.0, 5.0 to 0.0)
        assertEquals(listOf(points[0], points[2]), TraceCurve.distinct(points, 0.2))
    }

    @Test
    fun samplesAreSpreadAlongEverySegment() {
        val samples = TraceCurve.samples(points(0.0 to 0.0, 9.0 to 0.0, 9.0 to 1.0), 3.0)
        assertEquals(points(0.0 to 0.0, 3.0 to 0.0, 6.0 to 0.0, 9.0 to 0.0), samples)
    }

    @Test
    fun theCurvePassesThroughEveryPointWithoutStraying() {
        val corners = points(0.0 to 0.0, 10.0 to 10.0, 20.0 to 0.0, 30.0 to 10.0)
        val bends = TraceCurve.bends(corners)
        assertEquals(corners.drop(1), bends.map { it.end })
        val card = PlaneBox(-2.0, -2.0, 34.0, 14.0)
        assertTrue(bends.flatMap { listOf(it.first, it.second) }.all { it in card })
        assertFalse(TraceCurve.bends(corners.take(2)).isEmpty())
        assertTrue(TraceCurve.bends(emptyList()).isEmpty())
    }

    @Test
    fun aStraightRunStaysStraight() {
        val bend = TraceCurve.controls((0 until 4).map { PlanePoint(it * 10.0, 0.0) })
        assertTrue(abs(bend.first.y) < 0.001 && abs(bend.second.y) < 0.001)
        assertTrue(bend.first.x > 10 && bend.second.x < 20)
    }
}

class TraceLabelsTest {
    private val size = PlaneSize(300.0, 170.0)
    private val text = PlaneSize(60.0, 16.0)

    private fun ring(across: Double, down: Double) = PlaneBox(across - 6, down - 6, 12.0, 12.0)

    @Test
    fun aFreeEndHasItsNameOnTheRight() {
        val labels = TraceLabels(size, line = emptyList(), rings = listOf(ring(100.0, 80.0)))
        val box = checkNotNull(labels.place(listOf(TraceName(text, isMain = true))).single())
        assertEquals(110.0, box.left, 0.0)
        assertEquals(80.0, box.middleY, 0.0)
    }

    @Test
    fun aNameMovesAwayFromTheLineAndTheEdge() {
        val line = TraceCurve.samples(points(100.0 to 80.0, 290.0 to 80.0), 3.0)
        val labels = TraceLabels(size, line, listOf(ring(100.0, 80.0), ring(290.0, 80.0)))
        val (first, last) = labels.place(List(2) { TraceName(text, isMain = true) }).map(::checkNotNull)
        assertTrue(first.right < 100)
        assertTrue(last.right <= 292 && (last.bottom < 80 || last.top > 80))
        assertFalse(first.intersects(last))
    }

    @Test
    fun aBranchNameWithoutRoomIsLeftOut() {
        val line = (0 until 300).flatMap { column -> (0 until 34).map { PlanePoint(column.toDouble(), it * 5.0) } }
        val labels = TraceLabels(size, line, listOf(ring(100.0, 80.0), ring(200.0, 80.0)))
        val (main, branch) = labels.place(listOf(TraceName(text, isMain = true), TraceName(text, isMain = false)))
        assertNotNull(main)
        assertNull(branch)
    }
}

class TraceSketchTest {
    private fun sketch(trace: LineTrace): TraceSketch =
        TraceSketch.of(trace, TraceFrame(checkNotNull(trace.area), width = 361.0))

    private fun station(id: String, east: Double, north: Double = 0.0): StationSummary {
        val degrees = 111_320.0
        return StationSummary(
            id = id,
            name = LocalizedText(id, id),
            reading = null,
            coordinate = Coordinate(35 + north / degrees, 135 + east / (degrees * cos(Math.toRadians(35.0)))),
            city = null,
        )
    }

    private fun run(stations: List<StationSummary>): TraceRun =
        TracePlanner.run(stations, own = emptyList()) { _, _ -> emptyList() }

    @Test
    fun everyStationOfTheNaraLineIsABeadSmallerThanTheLine() {
        val nara = sketch(LineSample.nara.trace)
        assertEquals(21, nara.dots.size)
        assertTrue(checkNotNull(nara.dotRadius) * 2 < TraceSketch.LINE_WIDTH)
        assertEquals(listOf("Kyōto Station", "Nara Station"), nara.marks.map { it.name.english })
        assertTrue(nara.nearby.isNotEmpty())
        val line = nara.paths.flatMap { TraceCurve.samples(it, 1.0) }
        assertTrue(nara.dots.all { dot -> line.minOf { TraceCurve.distance(it, dot) } < 1.5 })
    }

    @Test
    fun beadsAreLeftOutWhenTheyWouldTouch() {
        val crowded = (0 until 150).map { station("$it", it * 1_000.0) }
        assertNull(sketch(LineTrace(runs = listOf(run(crowded)))).dotRadius)
        assertNull(sketch(LineTrace(runs = listOf(run(crowded.take(1))))).dotRadius)
    }

    @Test
    fun aBranchThatEndsOnTheMainLineHasNoMark() {
        val stations = listOf(0.0, 10_000.0, 20_000.0).map { station("$it", it) }
        val branch = listOf(stations[1], station("near", 10_000.0, 300.0))
        val trace = LineTrace(runs = listOf(run(stations), run(branch)))
        assertEquals(3, trace.ends.size)
        assertEquals(2, sketch(trace).marks.size)
    }

    @Test
    fun aLineWithoutStationsDrawsNothing() {
        val area = checkNotNull(LineSample.nara.trace.area)
        val empty = TraceSketch.of(LineTrace(), TraceFrame(area, width = 361.0))
        assertTrue(empty.paths.isEmpty() && empty.dots.isEmpty() && empty.marks.isEmpty())
        assertNull(empty.dotRadius)
    }
}

class LineMapColorTest {
    private fun color(hex: String): SRGB = checkNotNull(SRGB.parse(hex))

    @Test
    fun darkLinesAreLightenedUntilTheyShowOnTheCard() {
        val shinkansen = color("0000CD")
        val readable = LineMapColor.readable(shinkansen)
        assertTrue(shinkansen.contrast(LineMapColor.background) < 2)
        assertTrue(readable.contrast(LineMapColor.background) >= LineMapColor.CONTRAST)
        assertTrue(readable.blue > readable.red)
        val darkest = LineMapColor.readable(LineMapColor.background)
        assertTrue(darkest.contrast(LineMapColor.background) >= LineMapColor.CONTRAST)
    }

    @Test
    fun linesThatAlreadyShowKeepTheirColor() {
        assertEquals(color("B67C2B"), LineMapColor.line("B67C2B"))
        assertEquals(LineColor.fallback, LineMapColor.line(null))
    }

    @Test
    fun beadsAreDarkOnlyOnLinesTooPaleForWhite() {
        listOf("FFFF00", "FFD700", "FFCC00", "FFC0CB").forEach {
            assertEquals(it, LineMapColor.background, LineMapColor.bead(it))
        }
        listOf("B67C2B", "0000CD", "9ACD32", "FFA500").forEach {
            assertEquals(it, SRGB.white, LineMapColor.bead(it))
        }
        assertEquals(SRGB.white, LineMapColor.bead(null))
    }
}
