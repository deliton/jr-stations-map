package net.sakurabit.japanstationmap.feature.station

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.HistorySample
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.MapScale
import net.sakurabit.japanstationmap.core.data.OtherLine
import net.sakurabit.japanstationmap.core.data.PlaneSize
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.data.TownFact
import net.sakurabit.japanstationmap.core.data.TownHistory
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class StationFactsTest {
    private val kyoto = StationSample.kyoto

    @Test
    fun titleLinesNameThePlaceReadingAndCompanies() {
        val subtitle = StationFacts.subtitle(kyoto)
        assertEquals("きょうとえき · JR東海・JR西日本", subtitle.japanese)
        assertEquals("きょうとえき · JR Central and JR West", subtitle.english)
        assertTrue(StationFacts.subtitle(StationSample.bare).japanese.isEmpty())
    }

    @Test
    fun threeCompaniesReadAsAList() {
        assertEquals("A, B, and C", StationFacts.englishList(listOf("A", "B", "C")))
        assertEquals("A", StationFacts.englishList(listOf("A")))
        assertEquals("", StationFacts.englishList(emptyList()))
    }

    @Test
    fun theEyebrowFallsBackFromCityToPrefectureToName() {
        val noCity = kyoto.copy(summary = kyoto.summary.copy(city = null))
        assertEquals(kyoto.summary.city, StationFacts.eyebrow(kyoto))
        assertEquals(kyoto.prefecture, StationFacts.eyebrow(noCity))
        assertEquals(kyoto.summary.name, StationFacts.eyebrow(noCity.copy(prefecture = null)))
    }

    @Test
    fun otherCompaniesLinesAreOneSentence() {
        val text = StationFacts.otherLines(kyoto.otherLines)
        assertEquals("この駅にはほかに京都市烏丸線も乗り入れています。", text?.japanese)
        assertEquals("Also at this station: Kyoto City Karasuma Line.", text?.english)
        assertNull(StationFacts.otherLines(emptyList()))
    }

    @Test
    fun anotherCompanysLineWithoutAnOperatorNameStillReads() {
        val text = StationFacts.otherLines(listOf(OtherLine(null, LocalizedText("烏丸線", "Karasuma Line"))))
        assertEquals("この駅にはほかに烏丸線も乗り入れています。", text?.japanese)
        assertEquals("Also at this station: Karasuma Line.", text?.english)
    }

    @Test
    fun aTownWithoutHighlightsHasNoFact() {
        val quiet = TownHistory("t", StationSample.town.name, emptyList(), emptyList(), emptyList())
        assertNull(TownFact.of(quiet))
        assertNull(TownFact.of(null))
        assertEquals("CC BY-SA 4.0", TownFact.of(StationSample.town)?.source?.license)
    }

    @Test
    fun theHistoryTabIsOfferedOnlyWhenThereIsHistory() {
        val content = StationPreview.content
        assertEquals(StationSection.entries, content.sections)
        val silent = content.copy(history = HistorySample.empty)
        assertEquals(listOf(StationSection.Overview, StationSection.Explore), silent.sections)
    }
}

class StationTracksTest {
    private val station = Coordinate(34.985556, 135.758611)

    @Test
    fun theTrackIsCutToTheNeighbourhoodOfTheStation() {
        val scale = MapScale(origin = station, metersPerPoint = 1.0)
        val line = listOf(-30_000.0, -12_000.0, -1_000.0, 1_000.0, 12_000.0, 30_000.0)
            .map { scale.coordinate(PlaneSize(it, 0.0)) }
        assertEquals(listOf(line.subList(1, 5)), StationTracks.clipped(line, station))
        val away = line.map { Coordinate(it.latitude + 1, it.longitude) }
        assertTrue(StationTracks.clipped(away, station).isEmpty())
        assertEquals(2, StationTracks.clipped(line + line.reversed().drop(1), station).size)
    }
}
