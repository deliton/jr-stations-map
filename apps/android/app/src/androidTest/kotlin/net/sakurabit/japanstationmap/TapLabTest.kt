package net.sakurabit.japanstationmap

import android.app.UiAutomation
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.view.InputDevice
import android.view.MotionEvent
import androidx.compose.ui.geometry.Offset
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class TapLabTest {
    @get:Rule
    val phone = Phone()

    @Test
    fun busy() {
        phone.start()
        phone.see(MapLook.KYOTO, seconds = 30)
        phone.rest { phone.frame(MapLook.KYOTO) }
        val hand = InstrumentationRegistry.getInstrumentation().uiAutomation
        for (kind in listOf("old", "new", "old", "new")) {
            phone.finger.tap(phone.frame(MapLook.KYOTO).center)
            phone.until("Kyoto") { phone.isSelected(MapLook.KYOTO) }
            Thread.sleep(3_000)
            phone.compose.waitForIdle()
            val spot = phone.frame(MapLook.NISHIOJI).center
            Handler(Looper.getMainLooper()).post { SystemClock.sleep(700) }
            if (kind == "old") old(hand, spot) else phone.finger.tap(spot)
            Thread.sleep(3_000)
            phone.compose.waitForIdle()
            println("TAPLAB $kind finger, busy thread, chosen ${phone.isSelected(MapLook.NISHIOJI)}")
        }
    }

    private fun old(hand: UiAutomation, spot: Offset) {
        val start = SystemClock.uptimeMillis()
        for (action in listOf(MotionEvent.ACTION_DOWN, MotionEvent.ACTION_MOVE, MotionEvent.ACTION_UP)) {
            val event = MotionEvent.obtain(start, SystemClock.uptimeMillis(), action, spot.x, spot.y, 0)
            event.source = InputDevice.SOURCE_TOUCHSCREEN
            hand.injectInputEvent(event, true)
            SystemClock.sleep(25)
        }
    }
}
