package net.sakurabit.japanstationmap.core.data

import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class StationSearchTest {
    private fun search(query: String): SearchResults = runBlocking { Bundled.library.search(query) }

    @Test
    fun kyotoStationIsTheFirstAnswer() {
        for (query in listOf("kyoto", "Kyōto", "京都", "きょうと")) {
            val results = search(query)
            assertEquals(query, Bundled.KYOTO, results.stations.first().id)
            assertEquals(query, results.query)
        }
        StationLibrary(Bundled.file).use { library ->
            val results = runBlocking { library.search("KYOTO") }
            assertEquals(Bundled.KYOTO, results.stations.first().id)
            assertEquals("KYOTO", results.query)
        }
    }

    @Test
    fun linesMatchWithoutMacrons() {
        val results = search("tokaido")
        assertTrue(results.lines.any { it.name.english == "Tōkaidō Shinkansen" })
        assertTrue(results.stations.isEmpty())
    }

    @Test
    fun japaneseMatchesInsideTheName() {
        assertEquals(listOf("嵯峨野線"), search("嵯峨野").lines.map { it.name.japanese })
        assertEquals("JR京都線", search("京都線").lines.first().name.japanese)
    }

    @Test
    fun punctuationFindsNothing() {
        for (query in listOf("", "   ", "-", "\"", "*", "(")) assertTrue(query, search(query).isEmpty)
    }

    @Test
    fun searchOperatorsAreReadAsWords() {
        assertTrue(search("AND").places.any { it.name.english.contains("and", ignoreCase = true) })
    }

    @Test
    fun placesAreFoundByName() {
        val tower = search("Kyoto Tower").places.first()
        assertEquals("Q1201304", tower.id)
        assertEquals("view", tower.category)
        assertEquals("Shimogyō-ku, Kyoto", tower.city?.english)
        for (query in listOf("toji", "Tō-ji", "東寺")) assertEquals(query, "Q1046403", search(query).places.first().id)
    }

    @Test
    fun nothingMatchesNonsense() {
        assertTrue(search("zzzzqx").isEmpty)
        assertEquals(SearchResults("x", emptyList(), emptyList(), emptyList()), SearchResults.none("x"))
    }

    @Test
    fun resultsAreCapped() {
        assertEquals(SearchQuery.LIMIT, search("駅").stations.size)
    }

    @Test
    fun linesAreFoundByReadingRomajiAndName() {
        for (query in listOf("sanyo", "San'yō", "さんよう", "山陽")) {
            assertTrue(query, search(query).lines.any { it.name.japanese == "山陽本線" })
        }
        assertTrue(search("toji").lines.none { it.name.english == "Yamatoji Line" })
    }

    @Test
    fun stationsAreFoundWithoutHyphensInKatakanaAndFullWidth() {
        for (query in listOf("shinosaka", "Shin-Osaka", "シンオオサカ", "ｓｈｉｎｏｓａｋａ")) {
            assertEquals(query, "新大阪駅", search(query).stations.first().name.japanese)
        }
    }

    @Test
    fun stationResultsCarryTheLinesPeopleKnow() {
        val lines = search("kyoto").stationLines.getValue(Bundled.KYOTO).map { it.name.japanese }
        assertTrue("JR京都線" in lines && "奈良線" in lines && "東海道本線" !in lines)
        assertEquals(lines.distinct(), lines)
        assertTrue(Bundled.library.lines.serving(emptyList()).isEmpty())
    }

    @Test
    fun ftsQueryQuotesEveryWord() {
        assertEquals("\"kyo\"* \"to\"*", SearchQuery.ftsQuery("kyo  to"))
        assertEquals("\"kyo\"* \"to\"*", SearchQuery.ftsQuery("kyo\u3000to"))
        assertEquals("\"ab\"*", SearchQuery.ftsQuery("a\"b"))
        assertEquals("\"\"", SearchQuery.ftsQuery(" \" "))
    }

    @Test
    fun katakanaIsAlsoSearchedAsHiragana() {
        val query = SearchQuery(" キョウト ")
        assertEquals("キョウト", query.text)
        assertEquals("きょうと", query.kana)
        assertEquals("(\"キョウト\"*) OR (\"きょうと\"*)", query.match)
        assertEquals("\"kyoto\"*", SearchQuery("kyoto").match)
        assertEquals("kyoto", SearchQuery("ｋｙｏｔｏ").text)
        assertEquals("ガ", SearchQuery("ｶﾞ").text)
    }

    @Test
    fun aLongMarkRepeatsTheVowelBeforeIt() {
        assertEquals("すうぱあ", Kana.hiragana("スーパー"))
        assertEquals("らあめん", Kana.hiragana("らーめん"))
        assertEquals("んー", Kana.hiragana("ンー"))
        assertEquals("ー", Kana.hiragana("ー"))
        assertEquals("かけわ\u3099ゔゝゞ", Kana.hiragana("ヵヶヷヴヽヾ"))
        assertEquals("京都 JR", Kana.hiragana("京都 JR"))
    }
}
