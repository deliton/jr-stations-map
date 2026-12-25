package net.sakurabit.japanstationmap

import androidx.activity.compose.PredictiveBackHandler
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.key
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.clearAndSetSemantics
import kotlin.coroutines.cancellation.CancellationException
import net.sakurabit.japanstationmap.core.design.LocalHoldsMotion
import net.sakurabit.japanstationmap.core.design.LocalScreenIsFront

private const val PARALLAX = 0.3f
private const val DIMMING = 0.1f

@Composable
fun ScreenStack(
    router: Router,
    home: @Composable (isCovered: Boolean) -> Unit,
    screen: @Composable (StackEntry) -> Unit,
    modifier: Modifier = Modifier
) {
    val motion = remember(router) { StackMotion(router.entries) }
    LaunchedEffect(router.entries) { motion.show(router.entries) }
    PeelBack(router, motion)
    Box(modifier.fillMaxSize()) {
        StackLayer(motion, depth = 0) { home(motion.coversHome || router.isSearching) }
        motion.layers.forEachIndexed { index, entry ->
            key(entry.key) {
                StackLayer(motion, depth = index + 1) { screen(entry) }
            }
        }
    }
}

@Composable
private fun PeelBack(router: Router, motion: StackMotion) {
    PredictiveBackHandler(enabled = router.entries.isNotEmpty() && !router.isSearching) { swipe ->
        try {
            swipe.collect { motion.peel(it.progress) }
            router.back()
        } catch (cancelled: CancellationException) {
            motion.settle(1f)
            throw cancelled
        }
    }
}

@Composable
private fun StackLayer(motion: StackMotion, depth: Int, content: @Composable () -> Unit) {
    val isFront = depth == motion.layers.size
    val holdsMotion = LocalHoldsMotion.current || !isFront
    CompositionLocalProvider(LocalScreenIsFront provides isFront, LocalHoldsMotion provides holdsMotion) {
        Box(
            Modifier
                .fillMaxSize()
                .drawWithContent {
                    if (!motion.isShown(depth)) return@drawWithContent
                    drawContent()
                    if (!isFront) drawRect(Color.Black, alpha = DIMMING * (1 - motion.shift))
                }
                .graphicsLayer {
                    val away = if (isFront) motion.shift else -PARALLAX * (1 - motion.shift)
                    translationX = if (depth == 0 && isFront) 0f else away * size.width
                }
                .pointerInput(Unit) {}
                .then(if (isFront) Modifier else Modifier.clearAndSetSemantics {})
        ) { content() }
    }
}
