package net.sakurabit.japanstationmap.feature.map

import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.pointer.AwaitPointerEventScope
import androidx.compose.ui.input.pointer.PointerEventPass
import androidx.compose.ui.input.pointer.changedToUpIgnoreConsumed

suspend fun AwaitPointerEventScope.awaitTap(): Offset? {
    val down = awaitFirstDown(requireUnconsumed = false, pass = PointerEventPass.Initial)
    while (true) {
        val event = awaitPointerEvent(PointerEventPass.Initial)
        val change = event.changes.firstOrNull { it.id == down.id }
        val isStill =
            event.changes.size == 1 && change != null &&
                (change.position - down.position).getDistance() <= viewConfiguration.touchSlop &&
                change.uptimeMillis - down.uptimeMillis < viewConfiguration.longPressTimeoutMillis
        if (!isStill) return null
        if (change.changedToUpIgnoreConsumed()) return down.position
    }
}
