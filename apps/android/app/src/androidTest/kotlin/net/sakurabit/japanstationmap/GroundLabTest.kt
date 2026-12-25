package net.sakurabit.japanstationmap

import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class GroundLabTest {
    @get:Rule
    val phone = Phone()

    @Test
    fun explore() {
        phone.start("nearby/Q801046")
        phone.see("explore.map")
        phone.shoot("lab-explore", settle = 8_000)
        phone.tap("segment.overview")
        phone.tap("segment.explore")
        phone.shoot("lab-explore-again", settle = 8_000)
    }

    @Test
    fun place() {
        phone.start("place/Q1201304")
        phone.see("place.Q1201304")
        phone.shoot("lab-place-top", settle = 8_000)
        phone.credits()
        phone.shoot("lab-place", settle = 8_000)
    }
}
