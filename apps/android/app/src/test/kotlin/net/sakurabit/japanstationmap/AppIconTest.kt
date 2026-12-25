package net.sakurabit.japanstationmap

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.drawable.AdaptiveIconDrawable
import androidx.core.graphics.createBitmap
import androidx.core.graphics.get
import androidx.core.graphics.scale
import androidx.test.core.app.ApplicationProvider
import java.io.File
import kotlin.math.abs
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36])
class AppIconTest {
    private val app = ApplicationProvider.getApplicationContext<Context>()
    private val icon = app.getDrawable(R.mipmap.ic_launcher) as AdaptiveIconDrawable

    private fun drawn(): Bitmap {
        val whole = SIDE * 3 / 2
        val edge = (whole - SIDE) / 2
        val bitmap = createBitmap(SIDE, SIDE)
        val canvas = Canvas(bitmap)
        for (layer in listOf(icon.background, icon.foreground)) {
            layer.setBounds(-edge, -edge, whole - edge, whole - edge)
            layer.draw(canvas)
        }
        return bitmap
    }

    private fun iphone(): Bitmap {
        val set = "apps/ios/JRStationsMap/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
        val bytes = File(checkNotNull(System.getProperty("jr.repository")), set).readBytes()
        return BitmapFactory.decodeByteArray(bytes, 0, bytes.size).scale(SIDE, SIDE)
    }

    private fun gap(one: Int, other: Int): Int = maxOf(
        abs(Color.red(one) - Color.red(other)),
        abs(Color.green(one) - Color.green(other)),
        abs(Color.blue(one) - Color.blue(other))
    )

    @Test
    fun theIconIsTheIphonesDrawing() {
        val ours = drawn()
        val theirs = iphone()
        val far = (0 until SIDE * SIDE).count { gap(ours[it % SIDE, it / SIDE], theirs[it % SIDE, it / SIDE]) > NEAR }
        assertTrue("$far of ${SIDE * SIDE} pixels differ", far < SIDE * SIDE / 100)
    }

    @Test
    fun theIconHasAOneColourVersion() {
        assertTrue(icon.monochrome != null)
    }

    private companion object {
        const val SIDE = 256
        const val NEAR = 24
    }
}
