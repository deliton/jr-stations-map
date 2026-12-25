package net.sakurabit.japanstationmap.feature.map

import android.os.SystemClock
import android.view.InputDevice
import android.view.MotionEvent
import android.view.MotionEvent.PointerCoords
import android.view.MotionEvent.PointerProperties
import net.sakurabit.japanstationmap.core.data.PlanePoint

class Fingers(private val density: Float, private val send: (MotionEvent) -> Unit) {
    fun pinch(middle: PlanePoint, from: Double, to: Double, millis: Int) {
        val start = SystemClock.uptimeMillis()
        val second = 1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT
        touch(start, 0, MotionEvent.ACTION_DOWN, pair(middle, from).take(1))
        touch(start, 0, MotionEvent.ACTION_POINTER_DOWN or second, pair(middle, from))
        for (time in STEP..millis step STEP) {
            touch(start, time, MotionEvent.ACTION_MOVE, pair(middle, from + (to - from) * time / millis))
        }
        touch(start, millis, MotionEvent.ACTION_POINTER_UP or second, pair(middle, to))
        touch(start, millis, MotionEvent.ACTION_UP, pair(middle, to).take(1))
    }

    private fun pair(middle: PlanePoint, span: Double) =
        listOf(PlanePoint(middle.x - span / 2, middle.y), PlanePoint(middle.x + span / 2, middle.y))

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
