package net.sakurabit.japanstationmap

import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.SemanticsMatcher
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class HomeFlowTest {
    @get:Rule
    val phone = Phone()

    private fun map(language: String, status: Regex, station: String) {
        phone.start(language = language)
        val counted = SemanticsMatcher("a count of stations") { node ->
            node.config.getOrNull(SemanticsProperties.TestTag) == "map.status" &&
                node.config.getOrNull(SemanticsProperties.Text).orEmpty().any { status.matches(it.text) }
        }
        phone.see(counted, seconds = 60)
        val named = SemanticsMatcher("a station called $station") { node ->
            node.config.getOrNull(SemanticsProperties.TestTag)?.startsWith("map.station.") == true &&
                node.config.getOrNull(SemanticsProperties.ContentDescription).orEmpty().any { station in it }
        }
        phone.see(named)
        phone.shoot("home-$language", settle = 8_000)
    }

    @Test
    fun theMapOpensInEnglish() = map("en", Regex("(\\d+ of )?\\d+ JR stations"), "Kyōto Station")

    @Test
    fun theMapOpensInJapanese() = map("ja", Regex("JRの駅 \\d+件(中\\d+件)?"), "京都駅")

    @Test
    fun anotherLanguageFallsBackToEnglish() = map("fr", Regex("(\\d+ of )?\\d+ JR stations"), "Kyōto Station")

    @Test
    fun theSheetOpensTheStationAndBackReturnsToTheMap() {
        phone.start()
        phone.tap("map.sheet.open")
        phone.see("station.Q801046")
        phone.shoot("station")
        phone.tap("screen.back")
        phone.see("map.sheet.open")
        assertTrue(phone.words(phone.see("map.sheet.name")).isNotEmpty())
    }
}
