package net.sakurabit.japanstationmap

import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class StationFlowTest {
    @get:Rule
    val phone = Phone()

    private fun kyoto(section: String? = null) {
        phone.start("station/Q801046")
        phone.see("station.Q801046")
        section?.let { phone.tap("segment.$it") }
    }

    private fun noCreditIn(card: String) {
        val inside = SemanticsMatcher("a credit") {
            it.config.getOrNull(SemanticsProperties.TestTag)?.startsWith("credit.") == true
        }
        assertFalse(phone.has(inside.and(hasAnyAncestor(hasTestTag(card)))))
    }

    @Test
    fun kyotoOpensWithItsTabs() {
        kyoto()
        phone.read("Kyōto Station")
        phone.read("Nara Line")
        for (name in listOf("overview", "history", "explore")) {
            phone.tap("segment.$name")
            phone.until("$name is chosen") { phone.isSelected("segment.$name") }
        }
        assertFalse(phone.isSelected("segment.overview"))
        assertEquals(1, phone.compose.onAllNodes(hasTestTag("station.sections")).fetchSemanticsNodes().size)
        val parts = phone.compose.onAllNodes(hasClickAction().and(hasAnyAncestor(hasTestTag("station.sections"))))
        val names = parts.fetchSemanticsNodes().indices.map { phone.words(parts[it]) }
        assertEquals(listOf("Overview", "History", "Explore"), names)
        phone.tap("screen.back")
        phone.see("home.search")
    }

    @Test
    fun kyotoCreditsItsPhotosAndArticlesOnceAtTheEnd() {
        kyoto()
        phone.reach("station.fact")
        noCreditIn("station.fact")
        val credits = phone.credits()
        for (source in listOf("下京区", "京都駅", "663highland")) {
            assertTrue("$source in $credits", credits.any { source in it })
        }
        phone.shoot("station-credits")
    }

    @Test
    fun openMapIsInEverySectionAndHandsTheStationToAMapsApp() {
        kyoto()
        for (section in listOf("history", "explore", "overview")) {
            phone.tap("segment.$section")
            phone.until("$section is chosen") { phone.isSelected("segment.$section") }
            phone.see("station.openMap").assertIsDisplayed()
            phone.see("screen.back").assertIsDisplayed()
            assertFalse(section, phone.frame("station.openMap").overlaps(phone.frame("screen.back")))
        }
        phone.tap("station.openMap")
        assertNotEquals("net.sakurabit.japanstationmap", phone.leaves())
    }

    @Test
    fun anUnknownStationSaysItIsNotFound() {
        phone.start("station/none")
        phone.read("Not found")
        phone.shoot("station-not-found")
        phone.tap("screen.back")
        phone.see("home.search")
    }

    @Test
    fun historyShowsTheTimelineWithItsSources() {
        kyoto("history")
        phone.see("history.timeline")
        phone.read("Timeline")
        phone.see(hasText("1877", substring = true).and(hasAnyAncestor(hasTestTag("history.timeline"))))
        noCreditIn("history.timeline")
        val credits = phone.credits()
        assertTrue("$credits", listOf("下京区", "京都駅").all { source -> credits.any { source in it } })
    }

    @Test
    fun historyOpensOnTheDescriptionAndEndsInThePresent() {
        kyoto("history")
        phone.see("history.title").assertIsDisplayed()
        assertTrue(phone.words("history.intro").isNotBlank())
        phone.reach("history.present")
        phone.shoot("history-present")
        phone.reach("history.nearby")
        phone.tap("history.nearby")
        phone.see("explore.header")
    }

    @Test
    fun curiositiesComeAfterTheTimeline() {
        kyoto("history")
        val end = phone.frame("history.timeline").bottom
        assertTrue(phone.frame("history.curiosities").top >= end)
        phone.reach("history.curiosities")
        if (phone.has(hasTestTag("history.curiosity.0"))) {
            phone.reach("history.curiosity.0")
            phone.tap("history.curiosity.0")
        }
        phone.reach("history.curiosity.0.text")
        assertTrue(phone.words("history.curiosity.0.text").isNotBlank())
        phone.shoot("history-curiosities")
    }

    @Test
    fun theClockIsLightOnlyOverTheDarkHeader() {
        kyoto()
        phone.until("a dark clock over Overview") { !phone.hasLightClock() }
        phone.tap("segment.history")
        phone.see("history.header")
        phone.until("a light clock over History") { phone.hasLightClock() }
        phone.reach("history.curiosities")
        phone.until("a dark clock below the header") { !phone.hasLightClock() }
    }
}
