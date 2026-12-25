package net.sakurabit.japanstationmap.feature.map

import androidx.compose.animation.animateContentSize
import androidx.compose.animation.core.AnimationSpec
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.Orientation
import androidx.compose.foundation.gestures.draggable
import androidx.compose.foundation.gestures.rememberDraggableState
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.requiredHeight
import androidx.compose.foundation.layout.wrapContentHeight
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.CompositingStrategy
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.nestedscroll.NestedScrollConnection
import androidx.compose.ui.input.nestedscroll.NestedScrollSource
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.layout.Measurable
import androidx.compose.ui.layout.MeasurePolicy
import androidx.compose.ui.layout.MeasureResult
import androidx.compose.ui.layout.MeasureScope
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.Velocity
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch
import net.sakurabit.japanstationmap.core.design.ContinuousShape
import net.sakurabit.japanstationmap.core.design.HeightLimit
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.Motion
import net.sakurabit.japanstationmap.core.design.StationSkeletonPage
import net.sakurabit.japanstationmap.core.design.reduceMotion

data class SheetRoom(val full: Dp, val under: Dp = 0.dp, val isCovered: Boolean = false)

@Composable
fun PullableSheet(
    room: SheetRoom,
    actions: SheetActions,
    modifier: Modifier = Modifier,
    pull: SheetPull = remember { SheetPull() },
    content: @Composable () -> Unit
) {
    SideEffect { pull.full = room.full.value.toDouble() }
    DisposableEffect(pull, room.isCovered) {
        if (room.isCovered) pull.reset()
        onDispose(pull::reset)
    }
    val hand = rememberSheetHand(pull, actions)
    val slide = rememberDraggableState { hand.move(it) }
    Layout(
        content = {
            SheetGround(pull)
            HeightLimit(
                limit = pull.ceiling.coerceAtMost(TALLEST_SHEET).dp,
                modifier =
                    Modifier.graphicsLayer {
                        alpha = (1 - pull.reveal).toFloat()
                        compositingStrategy = CompositingStrategy.ModulateAlpha
                    },
                extra = { pull.drop.dp.value * hand.density }
            ) {
                Box(Modifier.animateContentSize(Motion.respecting(reduceMotion(), Motion.snappy()))) { content() }
            }
        },
        modifier =
            modifier
                .fillMaxWidth()
                .nestedScroll(hand)
                .draggable(
                    state = slide,
                    orientation = Orientation.Vertical,
                    onDragStarted = { hand.start() },
                    onDragStopped = { hand.stop(it) }
                ),
        measurePolicy = remember(pull, room.under) { SheetPolicy(pull, room.under) }
    )
}

private class SheetPolicy(private val pull: SheetPull, private val under: Dp) : MeasurePolicy {
    override fun MeasureScope.measure(measurables: List<Measurable>, constraints: Constraints): MeasureResult {
        val sheet = measurables[1].measure(constraints.copy(minWidth = 0, minHeight = 0))
        pull.rest = sheet.height.toDp().value.toDouble()
        val lift = pull.lift.dp.roundToPx()
        val height = sheet.height + lift + under.roundToPx()
        val ground = measurables[0].measure(Constraints.fixed(constraints.maxWidth, height))
        return layout(constraints.maxWidth, maxOf(sheet.height - pull.drop.dp.roundToPx(), 0)) {
            ground.place(0, -lift)
            sheet.place(0, -lift)
        }
    }
}

private const val TALLEST_SHEET = 10_000.0

@Composable
private fun SheetGround(pull: SheetPull) {
    val shape = ContinuousShape(pull.radius.dp, bottomRadius = 0.dp)
    val page = JRColor.BgPage.color
    Box(
        Modifier
            .clearAndSetSemantics {}
            .background(JRColor.Surface.color, shape)
            .clip(shape)
    ) {
        if (pull.lift > 0) {
            Box(
                Modifier
                    .graphicsLayer { alpha = pull.reveal.toFloat() }
                    .drawBehind { drawRect(page) }
                    .wrapContentHeight(Alignment.Top, unbounded = true)
                    .requiredHeight(pull.full.dp)
            ) {
                StationSkeletonPage()
            }
        }
    }
}

@Composable
private fun rememberSheetHand(pull: SheetPull, actions: SheetActions): SheetHand {
    val latest = rememberUpdatedState(actions)
    val spring: AnimationSpec<Float>? = if (reduceMotion()) null else Motion.follow()
    val glide = rememberUpdatedState(spring)
    val scope = rememberCoroutineScope()
    val density = LocalDensity.current
    return remember(pull, scope, density) {
        SheetHand(pull, scope, density) { pull.finish(it, latest.value, glide.value) }
            .apply { canOpen = { latest.value.open != null } }
    }
}

private class SheetHand(
    private val pull: SheetPull,
    private val scope: CoroutineScope,
    ruler: Density,
    private val finish: suspend (SheetDrag) -> Unit
) : NestedScrollConnection {
    val density = ruler.density
    var canOpen: () -> Boolean = { false }
    private var distance = 0.0

    fun start() {
        distance = pull.travel
    }

    fun move(pixels: Float) {
        distance -= pixels / density
        pull.follow(distance, canOpen())
    }

    fun stop(pixelsPerSecond: Float) {
        val end = SheetDrag.Ended(distance, -pixelsPerSecond / density.toDouble())
        distance = 0.0
        scope.launch { finish(end) }
    }

    override fun onPreScroll(available: Offset, source: NestedScrollSource): Offset {
        if (distance >= 0 || available.y >= 0) return Offset.Zero
        val taken = maxOf(available.y, (distance * density).toFloat())
        move(taken)
        return Offset(0f, taken)
    }

    override fun onPostScroll(consumed: Offset, available: Offset, source: NestedScrollSource): Offset {
        if (source != NestedScrollSource.UserInput || available.y == 0f) return Offset.Zero
        if (available.y < 0 && !pull.fits) return Offset.Zero
        move(available.y)
        return Offset(0f, available.y)
    }

    override suspend fun onPreFling(available: Velocity): Velocity {
        if (distance == 0.0) return Velocity.Zero
        stop(available.y)
        return available
    }
}
