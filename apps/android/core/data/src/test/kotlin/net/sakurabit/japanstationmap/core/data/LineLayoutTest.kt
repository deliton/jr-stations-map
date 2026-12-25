package net.sakurabit.japanstationmap.core.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class LineLayoutTest {
    private fun stop(sequence: Int, id: String): LineStop =
        LineSampleStops.stop(sequence, id, LocalizedText(id, id), Coordinate(35.0, 135.0), code = null)

    @Test
    fun aLineWithoutBranchesIsOneGroup() {
        val groups = LineLayout.groups(LineSample.nara)
        assertEquals(listOf(LineGroupKind.Main), groups.map { it.kind })
        assertEquals(21, groups.first().stops.size)
    }

    @Test
    fun branchesFollowTheMainLineAndNameTheirJunction() {
        val groups = LineLayout.groups(LineSample.suigun)
        assertEquals(listOf(LineLayout.MAIN_ID, LineSampleStops.JUNCTION), groups.map { it.id })
        assertEquals(LineGroupKind.Branch(LocalizedText("上菅谷駅", "Kami-Sugaya Station")), groups[1].kind)
        assertEquals("Hitachi-Ōta Station", groups[1].stops.last().station.name.english)
    }

    @Test
    fun separatePiecesAndUnknownJunctionsHaveTheirOwnKind() {
        assertEquals(LineGroupKind.Part(3), LineLayout.kind("part-3", emptyMap()))
        assertEquals(LineGroupKind.Branch(null), LineLayout.kind("Q1", emptyMap()))
        assertEquals(LineGroupKind.Branch(null), LineLayout.kind("part-x", emptyMap()))
        assertEquals(LineGroupKind.Main, LineLayout.kind(LineLayout.MAIN_ID, emptyMap()))
    }

    @Test
    fun mainStopsComeFirstEvenWhenABranchIsListedEarlier() {
        val profile = LineProfile(LineSample.naraLine, listOf(stop(1, "B").copy(branch = "part-2"), stop(2, "M")))
        assertEquals(listOf(LineGroupKind.Main, LineGroupKind.Part(2)), LineLayout.groups(profile).map { it.kind })
    }

    @Test
    fun coveredStopsBecomeStretchesOfTheirPopularLine() {
        val stretches = LineLayout.stretches(LineSample.tokaido)
        val lines = listOf(LineSampleStops.BIWAKO_ID, LineSampleStops.KYOTO_ID, LineSampleStops.KOBE_ID)
        assertEquals(lines, stretches.map { it.line.id })
        assertEquals(listOf("米原駅", "京都駅", "三ノ宮駅"), stretches.map { it.start.name.japanese })
        assertEquals(listOf("山科駅", "大阪駅", "神戸駅"), stretches.map { it.end.name.japanese })
        assertEquals("${LineSampleStops.BIWAKO_ID} Q801158", stretches[0].id)
    }

    @Test
    fun aStretchEndsWhereNoPopularNameCoversTheLine() {
        val stops = listOf(
            stop(1, "A").copy(coveredBy = LineSampleStops.KYOTO_ID),
            stop(2, "B"),
            stop(3, "C").copy(coveredBy = LineSampleStops.KYOTO_ID),
            stop(4, "D").copy(coveredBy = "unknown"),
        )
        val profile = LineProfile(LineSample.tokaidoLine, stops, covering = listOf(LineSample.kyotoLine))
        val stretches = LineLayout.stretches(profile)
        assertEquals(listOf("A", "C"), stretches.map { it.start.id })
        assertEquals(listOf("A", "C"), stretches.map { it.end.id })
        assertTrue(LineLayout.stretches(LineSample.nara).isEmpty())
    }

    @Test
    fun stationNumbersDropTheCompanyPrefix() {
        assertEquals("D01", LineLayout.number("JR-D01"))
        assertEquals("JY17", LineLayout.number("JY17"))
        assertNull(LineLayout.number(""))
        assertNull(LineLayout.number(null))
    }

    @Test
    fun aStationListedTwiceCountsOnce() {
        val stop = LineSampleStops.naraStops[0]
        val profile = LineProfile(LineSample.naraLine, listOf(stop, stop.copy(sequence = 30, code = null)))
        assertEquals(1, LineLayout.stationCount(profile))
        assertEquals(21, LineLayout.stationCount(LineSample.nara))
    }

    @Test
    fun coveringLinesAreListedOnceInTheOrderTheyAppear() {
        val expected = listOf(LineSampleStops.BIWAKO_ID, LineSampleStops.KYOTO_ID, LineSampleStops.KOBE_ID)
        assertEquals(expected, LineQueries.coveringIds(LineSampleStops.tokaidoStops))
    }

    @Test
    fun aLineWithoutEndsShowsItsCompany() {
        assertEquals(LocalizedText("京都 → 奈良", "Kyōto → Nara"), LineSample.naraLine.direction)
        val endless = LineSample.naraLine.copy(towardStart = null)
        assertEquals(endless.operatorName, endless.direction)
    }

    @Test
    fun aStopKnowsItsBranchAndItsPlaceInTheList() {
        val stop = stop(4, "A").copy(branch = "B")
        assertEquals("4 A", stop.id)
        assertEquals("B", stop.leaves)
        assertEquals("J", stop.copy(junction = "J").leaves)
    }
}
