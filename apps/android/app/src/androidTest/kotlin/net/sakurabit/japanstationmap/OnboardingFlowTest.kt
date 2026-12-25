package net.sakurabit.japanstationmap

import android.os.Bundle
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.test.assertCountEquals
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasTestTag
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class OnboardingFlowTest {
    @get:Rule
    val phone = Phone()

    @Test
    fun withoutTheLocationTheMapStillOpensAndIsRemembered() {
        val slow = Bundle().apply { putFloat(LaunchOptions.SPLASH_SECONDS, 4f) }
        phone.start(onboarding = Onboarding.Pending, extras = slow)
        phone.see("splash")
        phone.read("Japan Station Map")
        phone.see("onboarding.continue")
        phone.read("Continue")
        phone.read("See the stations around you")
        phone.compose.onAllNodes(hasClickAction()).assertCountEquals(1)
        phone.shoot("onboarding")
        phone.tap("onboarding.continue")
        phone.answerLocation("permission_deny_button")
        phone.see("home.search")
        phone.until("Kyoto in the sheet", seconds = 30) { phone.words("map.sheet.name") == "Kyōto Station" }
        phone.tap("map.locate")
        phone.readsDialog("Location is off")
        phone.readsDialog("Open Settings")
        phone.shoot("location-off")
        phone.pressDialog("Close")
        val before = phone.rest { phone.frame(MapLook.KYOTO) }.center
        phone.finger.drag(Offset(60f, 330f) * phone.density, Offset(70f, 0f) * phone.density)
        val after = phone.rest { phone.frame(MapLook.KYOTO) }.center
        assertTrue("from $before to $after", after.x - before.x > 30 * phone.density)
        assertEquals("Kyōto Station", phone.words("map.sheet.name"))
        phone.close()

        phone.start(onboarding = Onboarding.Remembered)
        phone.see("home.search")
        assertFalse(phone.has(hasTestTag("onboarding.continue")))
    }
}
