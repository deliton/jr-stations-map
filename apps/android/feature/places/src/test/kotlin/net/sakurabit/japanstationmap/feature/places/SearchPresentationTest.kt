package net.sakurabit.japanstationmap.feature.places

import net.sakurabit.japanstationmap.core.data.LineSample
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.PlaceSearchHit
import net.sakurabit.japanstationmap.core.data.SearchResults
import net.sakurabit.japanstationmap.core.data.TravelDistance
import net.sakurabit.japanstationmap.core.design.CreditLine
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class SearchPresentationTest {
    private val lines = with(LineSample) { listOf(kyotoLine, biwakoLine, naraLine, kobeLine, suigunLine) }
    private val titles = SearchTitles("Stations", "Lines", "Places")
    private val city = LocalizedText("京都市南区", "Minami-ku, Kyoto")
    private val kyoto = SearchSample.kyotoStation

    private fun hit(id: String, category: String, city: LocalizedText? = null) =
        PlaceSearchHit(id, category, this.city, city, kyoto.coordinate)

    @Test
    fun stationMetaNamesThreeLinesAndCountsTheRest() {
        val meta = SearchMeta.lines(lines)
        assertEquals("JR Kyoto Line · Biwako Line · Nara Line · 2 more", meta?.english)
        assertEquals("JR京都線 · 琵琶湖線 · 奈良線 · ほか2路線", meta?.japanese)
        assertEquals("JR Kyoto Line · Biwako Line", SearchMeta.lines(lines.take(2))?.english)
        assertNull(SearchMeta.lines(emptyList()))
    }

    @Test
    fun aStationWithoutLinesFallsBackToItsCity() {
        val result = SearchFindings.station(kyoto)
        assertEquals(kyoto.city, result.meta)
        assertTrue(result.lines.isEmpty())
        assertEquals("JR station", SearchFindings.station(kyoto.copy(city = null)).meta.english)
        val served = SearchFindings.station(kyoto, listOf(LineSample.naraLine))
        assertEquals("Nara Line", served.meta.english)
        assertEquals(listOf(LineSample.naraLine.name), served.lines.map { it.name })
    }

    @Test
    fun linesWithTheSameNameShowOneChip() {
        val twice = with(LineSample) { listOf(tokaidoLine, tokaidoLine, naraLine) }
        val chips = SearchFindings.station(kyoto, twice).lines
        assertEquals(listOf("東海道本線", "奈良線"), chips.map { it.name.japanese })
    }

    @Test
    fun placeCategoriesHaveANameInBothLanguages() {
        val names = mapOf(
            "view" to "View",
            "food" to "Food",
            "museum" to "Museum",
            "shrine" to "Shrine",
            "castle" to "Castle",
            "garden" to "Garden",
            "temple" to "Temple",
            "other" to "Temple"
        )
        for ((category, english) in names) {
            assertEquals(english, SearchMeta.category(category).english)
            assertTrue(SearchMeta.category(category).japanese.isNotEmpty())
        }
    }

    @Test
    fun placeMetaAddsTheCityWhenKnown() {
        val whole = LocalizedText("寺院 · 京都市南区", "Temple · Minami-ku, Kyoto")
        assertEquals(whole, SearchMeta.place(hit("P1", "temple", city)))
        val bare = hit("P2", "view")
        assertEquals("View", SearchMeta.place(bare).english)
        assertEquals("place/P2", SearchFindings.place(bare).id)
    }

    @Test
    fun openStreetMapIsCreditedOnceWhenAResultComesFromIt() {
        val osm = hit("osm:node/1", "food")
        val wikidata = hit("Q1", "view")
        val mixed = SearchResults("x", emptyList(), emptyList(), listOf(osm, wikidata, osm))
        assertEquals(listOf(CreditLine.Kind.OpenStreetMap), SearchMeta.credits(mixed).lines.map { it.kind })
        val plain = SearchResults("x", emptyList(), emptyList(), listOf(wikidata))
        assertTrue(SearchMeta.credits(plain).isEmpty)
    }

    @Test
    fun resultsShowTheDistanceOnlyWhenThePositionIsKnown() {
        val near = SearchFindings.groups(SearchSample.kyoto, titles, SearchSample.nearKyoto)
        val distances = near.associate { it.id to it.results.first().trailing }
        assertEquals(TravelDistance.Meters(420.0), distances["stations"])
        assertEquals(TravelDistance.Meters(210.0), distances["places"])
        assertNull(distances["lines"])
        assertTrue(SearchFindings.groups(SearchSample.kyoto, titles).flatMap { it.results }.all { it.trailing == null })
    }

    @Test
    fun groupsKeepTheirOrderAndLeaveOutTheEmptyOnes() {
        val results = SearchResults("kyo", listOf(kyoto), emptyList(), listOf(hit("Q1", "view")))
        val groups = SearchFindings.groups(results, titles)
        assertEquals(listOf("Stations", "Places"), groups.map { it.title })
        assertEquals(listOf("station/Q801046", "place/Q1"), groups.flatMap { it.results }.map { it.id })
        assertEquals("line/Q1157044-jr-west", SearchFindings.line(LineSample.naraLine).id)
        val nothing = SearchResults("x", emptyList(), emptyList(), emptyList())
        assertTrue(SearchFindings.groups(nothing, titles).isEmpty())
    }
}
