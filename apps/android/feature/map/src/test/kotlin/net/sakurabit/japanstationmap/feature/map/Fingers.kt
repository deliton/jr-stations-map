package net.sakurabit.japanstationmap.feature.map

import android.os.SystemClock
import android.view.InputDevice
import android.view.MotionEvent
import android.view.MotionEvent.PointerCoords
import android.view.MotionEvent.PointerProperties
import kotlin.math.cos
import kotlin.math.sin
import net.sakurabit.japanstationmap.core.data.PlanePoint

class Fingers(private val density: Float, private val middle: PlanePoint, private val send: (MotionEvent) -> Unit) {
    fun pinch(from: Double, to: Double, millis: Int) = play(millis) { pair(from + (to - from) * it, turn = 0.0) }

    fun twist(degrees: Double, millis: Int) = play(millis) { pair(span = 160.0, turn = Math.toRadians(degrees) * it) }

    private fun play(millis: Int, spots: (Double) -> List<PlanePoint>) {
        val start = SystemClock.uptimeMillis()
        val second = 1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT
        touch(start, 0, MotionEvent.ACTION_DOWN, spots(0.0).take(1))
        touch(start, 0, MotionEvent.ACTION_POINTER_DOWN or second, spots(0.0))
        for (time in STEP..millis step STEP) {
            touch(start, time, MotionEvent.ACTION_MOVE, spots(time.toDouble() / millis))
        }
        touch(start, millis, MotionEvent.ACTION_POINTER_UP or second, spots(1.0))
        touch(start, millis, MotionEvent.ACTION_UP, spots(1.0).take(1))
    }

    private fun pair(span: Double, turn: Double): List<PlanePoint> {
        val reach = PlanePoint(cos(turn) * span / 2, sin(turn) * span / 2)
        return listOf(middle - reach, middle + reach)
    }

    private fun touch(start: Long, time: Int, action: Int, points: List<PlanePoint>) {
        val hands = Array(points.size) { index -> PointerProperties().apply { id = index } }
        val spots = Array(points.size) { index -> spot(points[index]) }
        val source = InputDevice.SOURCE_TOUCHSCREEN
        val event =
            MotionEvent.obtain(
                start, start + time, action, points.size, hands, spots, 0, 0, 1f, 1f, 0, 0, source, 0
            )
        send(event)
        event.recycle()
    }

    private fun spot(point: PlanePoint) = PointerCoords().apply {
        x = (point.x * density).toFloat()
        y = (point.y * density).toFloat()
        pressure = 1f
        size = 1f
    }

    private companion object {
        const val STEP = 16
    }
}
