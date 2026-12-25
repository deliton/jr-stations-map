package net.sakurabit.japanstationmap

import androidx.compose.animation.core.Animatable
import androidx.compose.runtime.Stable
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import net.sakurabit.japanstationmap.core.design.Motion

@Stable
class StackMotion(entries: List<StackEntry>) {
    private val cover = Animatable(1f)
    var layers: List<StackEntry> by mutableStateOf(entries)
        private set
    private val isMoving by derivedStateOf { cover.value < 1f }

    val coversHome: Boolean by derivedStateOf { layers.isNotEmpty() && !isMoving }

    val shift: Float get() = 1f - cover.value

    fun isShown(depth: Int): Boolean = depth == layers.size || (isMoving && depth == layers.size - 1)

    suspend fun show(next: List<StackEntry>) {
        val top = layers.lastOrNull()
        if (next.lastOrNull() == top) {
            layers = next
            settle(1f)
        } else if (next.isEmpty() || next.size < layers.size) {
            layers = next + listOfNotNull(top)
            settle(0f)
            layers = next
            cover.snapTo(1f)
        } else {
            layers = next
            cover.snapTo(if (next.last().isInstant) 1f else 0f)
            settle(1f)
        }
    }

    suspend fun peel(share: Float) {
        cover.snapTo(1f - share)
    }

    suspend fun settle(target: Float) {
        cover.animateTo(target, Motion.follow())
    }
}
