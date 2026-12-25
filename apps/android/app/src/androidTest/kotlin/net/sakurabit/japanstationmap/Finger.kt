package net.sakurabit.japanstationmap

import android.app.UiAutomation
import android.os.SystemClock
import android.view.InputDevice
import android.view.MotionEvent
import android.view.MotionEvent.PointerCoords
import android.view.MotionEvent.PointerProperties
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.lerp

class Finger(private val phone: UiAutomation) {
    private var start = 0L
    private var now = 0L

    fun tap(point: Offset) = move(listOf(listOf(point, point)), millis = 50)

    fun drag(from: Offset, by: Offset, millis: Long = 600) {
        val path = (0..STEPS).map { lerp(from, from + by, it / STEPS.toFloat()) }
        move(listOf(path + List(REST) { path.last() }), millis)
    }

    fun pinch(center: Offset, from: Float, to: Float) {
        val halves = (0..STEPS).map { (from + (to - from) * it / STEPS) / 2 }
        val left = halves.map { center - Offset(it, 0f) }
        val right = halves.map { center + Offset(it, 0f) }
        move(listOf(left, right).map { it + List(REST) { _ -> it.last() } }, millis = 800)
    }

    private fun move(fingers: List<List<Offset>>, millis: Long) {
        val second = 1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT
        start = SystemClock.uptimeMillis()
        now = start
        send(MotionEvent.ACTION_DOWN, fingers.take(1).map { it.first() })
        if (fingers.size > 1) send(MotionEvent.ACTION_POINTER_DOWN or second, fingers.map { it.first() })
        for (step in fingers.first().indices) {
            val pause = millis / fingers.first().size
            SystemClock.sleep(pause)
            now += pause
            send(MotionEvent.ACTION_MOVE, fingers.map { it[step] })
        }
        if (fingers.size > 1) send(MotionEvent.ACTION_POINTER_UP or second, fingers.map { it.last() })
        send(MotionEvent.ACTION_UP, fingers.take(1).map { it.last() })
    }

    private fun send(action: Int, points: List<Offset>) {
        val hands = points.mapIndexed { index, _ ->
            PointerProperties().apply {
                id = index
                toolType = MotionEvent.TOOL_TYPE_FINGER
            }
        }
        val spots = points.map {
            PointerCoords().apply {
                x = it.x
                y = it.y
                pressure = 1f
                size = 1f
            }
        }
        val event = MotionEvent.obtain(
            start, now, action, points.size, hands.toTypedArray(), spots.toTypedArray(),
            0, 0, 1f, 1f, 0, 0, InputDevice.SOURCE_TOUCHSCREEN, 0
        )
        phone.injectInputEvent(event, true)
        event.recycle()
    }

    private companion object {
        const val STEPS = 24
        const val REST = 8
    }
}
