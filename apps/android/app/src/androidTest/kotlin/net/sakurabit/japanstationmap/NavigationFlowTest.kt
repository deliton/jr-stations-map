package net.sakurabit.japanstationmap

import androidx.compose.ui.test.assertIsDisplayed
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class NavigationFlowTest {
    @get:Rule
    val phone = Phone()

    @Test
    fun creditsOpenFromTheMapAndListTheSources() {
        phone.start()
        phone.tap("home.credits")
        phone.see("credits")
        assertEquals("Privacy policy", phone.words(phone.see("about.privacy")))
        assertEquals("Support", phone.words(phone.see("about.support")))
        phone.read("Line shapes")
        phone.read("Base map")
        phone.see("about.unofficial")
        phone.shoot("credits")
        phone.tap("screen.back")
        phone.see("home.search")
    }

    @Test
    fun theSourcesAreInJapaneseOnAJapanesePhone() {
        phone.start("credits", language = "ja")
        for (source in listOf("路線の形", "駅のデータ", "写真", "駅と町の文章", "都道府県と市区町村", "背景の地図")) phone.read(source)
        phone.shoot("credits-ja")
    }

    @Test
    fun theLineListsItsStationsAndOpensOne() {
        phone.start("line/Q1157044-jr-west")
        phone.see("line.Q1157044-jr-west")
        phone.read("Kyōto → Nara")
        phone.see("line.trace")
        assertTrue("D01" in phone.words(phone.see("line.stop.Q801046")))
        phone.shoot("line")
        phone.tap("line.stop.Q801046")
        phone.see("station.Q801046")
        phone.tap("segment.history")
        phone.see("history")
        phone.shoot("history")
        phone.tap("screen.back")
        phone.see("line.Q1157044-jr-west").assertIsDisplayed()
    }

    @Test
    fun thePlaybookOpensOnlyFromItsFlag() {
        phone.start(extras = phone.quick().apply { putBoolean(LaunchOptions.PLAYBOOK, true) })
        phone.see("playbook.list")
    }
}
