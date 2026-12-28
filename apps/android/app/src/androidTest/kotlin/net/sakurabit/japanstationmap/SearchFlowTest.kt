package net.sakurabit.japanstationmap

import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTextInput
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class SearchFlowTest {
    @get:Rule
    val phone = Phone()

    private fun search(text: String) {
        if (phone.has(hasTestTag("search.field"))) {
            phone.see(hasContentDescription("Clear search")).performClick()
        } else {
            phone.tap("home.search")
        }
        phone.see("search.field").performTextInput(text)
    }

    private fun result(text: String) = hasText(text, substring = true).and(hasClickAction())

    private fun open(text: String) {
        phone.see(result(text)).performScrollTo().performClick()
    }

    @Test
    fun searchFindsKyotoWithItsLinesAndOpensTheStation() {
        phone.start()
        search("kyoto")
        val kyoto = phone.words(phone.see(result("JR Kyoto Line ·")))
        assertTrue(kyoto, "Kyōto Station" in kyoto && "JR Kyoto Line ·" in kyoto)
        phone.shoot("search-results")
        open("JR Kyoto Line ·")
        phone.see("station.Q801046")
        phone.tap("screen.back")
        phone.see("home.search")
    }

    @Test
    fun noMatchSaysSoAndRecentSearchesComeBack() {
        phone.start()
        search("zzqx")
        phone.see("search.empty")
        phone.shoot("search-empty")
        search("nara")
        phone.see(result("Kyōto → Nara"))
        phone.shoot("search-nara")
        open("Kyōto → Nara")
        phone.see("line.Q1157044-jr-west")
        phone.tap("screen.back")
        phone.tap("home.search")
        phone.see(hasText("nara"))
        phone.shoot("search-recent")
    }

    @Test
    fun romajiWithoutHyphensFindsPlacesAndLines() {
        phone.start()
        search("sanyo")
        phone.see(hasText("San’yō Main Line", substring = true))
        search("toji")
        val temple = phone.words(phone.see(result("Tō-ji Temple")))
        assertTrue(temple, "Tō-ji Temple" in temple && "Temple · " in temple)
        open("Tō-ji Temple")
        phone.see("place.Q1046403")
    }

    @Test
    fun aParkAndAnOnsenAreNotCalledTemples() {
        phone.start()
        search("yoyogi park")
        val park = phone.words(phone.see(result("Yoyogi Park")))
        assertTrue(park, "Park · " in park && "Temple" !in park)
        search("beppu onsen")
        val onsen = phone.words(phone.see(result("Beppu Onsen")))
        assertTrue(onsen, "Onsen · " in onsen && "Temple" !in onsen)
        phone.shoot("search-onsen")
    }
}
