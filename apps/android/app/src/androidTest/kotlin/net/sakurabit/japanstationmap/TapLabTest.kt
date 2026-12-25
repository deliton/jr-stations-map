package net.sakurabit.japanstationmap

import androidx.compose.ui.geometry.Offset
import androidx.test.ext.junit.runners.AndroidJUnit4
import net.sakurabit.japanstationmap.core.data.Coordinate
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class TapLabTest {
    @get:Rule
    val phone = Phone()

    @Test
    fun quick() = walk(0)

    @Test
    fun slow() = walk(1_000)

    private fun say(text: String) = println("TAPLAB $text")

    private fun state() = "${phone.words("map.sheet.name")} | ${phone.words("map.status")} | " +
        "Y ${phone.tagged(Y)[Y]?.center} S ${phone.tagged(S)[S]?.center} chosen " +
        phone.tagged("map.station.").keys.filter(phone::isSelected)

    private fun walk(gap: Long) {
        phone.stand(Coordinate(35.6745, 139.7628))
        phone.start(onboarding = Onboarding.Pending)
        phone.tap("onboarding.continue")
        phone.allowLocation()
        phone.see(Y, seconds = 30)
        phone.rest { phone.frame(Y) }
        say("gap $gap start ${state()} pins ${phone.tagged("map.place.")}")
        for ((across, down) in listOf(0.5f to 0.5f, 0.1f to 0.9f, 0.9f to 0.9f)) {
            val near = phone.frame(Y)
            for ((tag, point) in listOf(
                S to phone.frame(S).center,
                Y to near.topLeft + Offset(near.width * across, near.height * down)
            )) {
                phone.finger.tap(point)
                say("tap $tag at $point")
                val end = System.currentTimeMillis() + 4_000
                while (System.currentTimeMillis() < end) {
                    phone.compose.waitForIdle()
                    val chosen = phone.has(androidx.compose.ui.test.hasTestTag(tag)) && phone.isSelected(tag)
                    if (chosen) break
                    Thread.sleep(50)
                }
                say("after ${System.currentTimeMillis() - end + 4_000} ms ${state()}")
                Thread.sleep(gap)
                phone.compose.waitForIdle()
            }
        }
        phone.shoot("tap-$gap")
    }

    private companion object {
        const val Y = "map.station.Q801655"
        const val S = "map.station.Q801436"
    }
}
