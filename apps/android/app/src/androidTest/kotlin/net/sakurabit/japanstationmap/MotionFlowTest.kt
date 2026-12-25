package net.sakurabit.japanstationmap

import android.graphics.Bitmap
import android.graphics.Color
import androidx.test.ext.junit.runners.AndroidJUnit4
import kotlin.math.abs
import org.junit.After
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class MotionFlowTest {
    private val phone = Phone()

    @After
    fun rest() {
        phone.close()
        phone.animate(isOn = true)
    }

    @Test
    fun theShinkansenLineMovesUnlessThePhoneAsksForLessMotion() {
        phone.animate(isOn = true)
        val moving = film()
        phone.close()
        phone.animate(isOn = false)
        val still = film()
        assertTrue("moving $moving, still $still", moving.max() > 200 && still.max() < 50)
    }

    private fun film(): List<Int> {
        phone.start()
        val kyoto = phone.described("Kyōto Station")
        Thread.sleep(8_000)
        val left = kyoto.right + (40 * phone.density).toInt()
        val top = kyoto.centerY() - (40 * phone.density).toInt()
        val height = (120 * phone.density).toInt()
        val pictures = List(6) {
            Thread.sleep(150)
            val whole = phone.picture()
            Bitmap.createBitmap(whole, left, top, whole.width - left, height)
        }
        return pictures.zipWithNext(::changed)
    }

    private fun changed(before: Bitmap, after: Bitmap): Int {
        val old = IntArray(before.width * before.height)
        val new = IntArray(old.size)
        before.getPixels(old, 0, before.width, 0, 0, before.width, before.height)
        after.getPixels(new, 0, after.width, 0, 0, after.width, after.height)
        return old.indices.count { abs(Color.red(old[it]) - Color.red(new[it])) > 24 }
    }
}
