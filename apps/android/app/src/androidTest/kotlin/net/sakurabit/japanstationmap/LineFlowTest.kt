package net.sakurabit.japanstationmap

import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.performScrollToNode
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class LineFlowTest {
    @get:Rule
    val phone = Phone()

    private fun open(line: String) {
        phone.start("line/$line")
        phone.see("line.$line")
    }

    @Test
    fun aPopularLineLeadsToItsOfficialLineAndBack() {
        open("Q1195820-jr-west")
        assertTrue("Tōkaidō Main Line" in phone.words("line.section.1"))
        phone.tap("line.section.1")
        phone.see("line.Q1190152-jr-west")
        phone.see("line.stretch.Q804135-jr-west")
        phone.shoot("line-tokaido")
        phone.tap("line.stretch.Q1195820-jr-west")
        phone.see("line.section.1")
    }

    @Test
    fun branchStationsHaveTheirOwnSection() {
        val suigun = "Q1056202-jr-east"
        open(suigun)
        val list = phone.see("line.$suigun")
        list.performScrollToNode(hasTestTag("line.group.title.main"))
        list.performScrollToNode(hasTestTag("line.group.title.Q6357196"))
        assertTrue("kami-sugaya" in phone.words("line.group.title.Q6357196").lowercase())
        phone.shoot("line-branch")
    }
}
