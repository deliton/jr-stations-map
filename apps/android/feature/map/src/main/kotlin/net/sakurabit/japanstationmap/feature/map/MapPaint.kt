package net.sakurabit.japanstationmap.feature.map

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.AnimationSpec
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.remember
import androidx.compose.runtime.snapshotFlow
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import net.sakurabit.japanstationmap.core.design.Motion
import net.sakurabit.japanstationmap.core.design.fontScale
import net.sakurabit.japanstationmap.core.design.isDarkMode
import net.sakurabit.japanstationmap.core.design.isJapanese
import net.sakurabit.japanstationmap.core.design.reduceMotion

@Composable
fun MapPaint(
    scene: MapScene,
    painter: MapPainter?,
) {
    val sheet = remember { StampSheet() }
    val ink = Triple(isDarkMode(), isJapanese(), fontScale())
    val spring = if (reduceMotion()) null else Motion.snappy<Float>()
    val wanted = MapStamps.wanted(scene)
    SideEffect { sheet.want(wanted, ink) }
    StampPress(sheet)
    if (painter == null) return
    LaunchedEffect(scene, painter) {
        paintLines(scene, painter)
        paintMarks(scene, painter, sheet)
    }
    LaunchedEffect(scene, painter, spring == null) {
        HubStage(painter) { stamp -> snapshotFlow { sheet.pressed[stamp] }.first { it != null } }
            .run(snapshotFlow { MapStamps.hub(scene.marks) }.distinctUntilChanged(), spring)
    }
}

object MapStamps {
    fun hub(marks: MapMarks): HubStamp? {
        val selected = marks.selected?.takeIf { marks.hub != null } ?: return null
        return HubStamp(selected, marks.labelIsAbove, marks.tagged[selected.id])
    }

    fun wanted(scene: MapScene): Set<Stamp> {
        val marks = scene.marks
        val pins = marks.places.map { PinStamp.of(it, scene.places.selected?.id) }
        val tags = marks.tagged.filterKeys { it != marks.selected?.id }.values.map { TagStamp(marks.dot, it) }
        return (pins + tags + listOfNotNull(UserStamp, hub(marks))).toSet()
    }
}

private fun CoroutineScope.paintLines(
    scene: MapScene,
    painter: MapPainter,
) {
    launch { snapshotFlow { scene.map.weight }.collect(painter::weigh) }
    launch { snapshotFlow { scene.links }.collect(painter::links) }
    launch { snapshotFlow { scene.location?.fix }.collect(painter::person) }
    launch {
        snapshotFlow { scene.map.lines to scene.map.express }.collectLatest { (lines, express) ->
            painter.lines(withContext(Dispatchers.Default) { LineFeatures.of(lines, express) })
            scene.showMotion()
        }
    }
}

private fun CoroutineScope.paintMarks(
    scene: MapScene,
    painter: MapPainter,
    sheet: StampSheet,
) {
    launch {
        snapshotFlow { Triple(scene.marks, scene.places.selected?.id, sheet.pressed) }
            .collect { (marks, selectedId, pressed) ->
                painter.stamps(pressed)
                painter.stations(marks)
                painter.places(marks, selectedId)
            }
    }
}

class HubStage(
    private val painter: MapPainter,
    private val isPressed: suspend (HubStamp) -> Unit,
) {
    private var shown: HubStamp? = null

    suspend fun run(
        hubs: Flow<HubStamp?>,
        spring: AnimationSpec<Float>?,
    ) {
        hubs.collectLatest { next ->
            if (next != null) isPressed(next)
            change(next, spring)
        }
    }

    private suspend fun change(
        next: HubStamp?,
        spring: AnimationSpec<Float>?,
    ) {
        val last = shown
        shown = next
        if (next != null && last?.station?.id == next.station.id) {
            painter.hub(next, HubSource.Arriving)
            painter.grow(HubSource.Arriving, 1.0, 1.0)
            return
        }
        painter.hub(last, HubSource.Leaving)
        painter.grow(HubSource.Arriving, SMALLEST, 0.0)
        painter.hub(next, HubSource.Arriving)
        pass(spring)
        painter.hub(null, HubSource.Leaving)
    }

    private suspend fun pass(spring: AnimationSpec<Float>?) =
        coroutineScope {
            val step = { share: Double ->
                painter.grow(HubSource.Arriving, SMALLEST + (1 - SMALLEST) * share, share)
                painter.grow(HubSource.Leaving, 1 - (1 - SMALLEST) * share, 1 - share)
            }
            if (spring != null) Animatable(0f).animateTo(1f, spring) { step(value.toDouble()) }
            step(1.0)
        }

    private companion object {
        const val SMALLEST = 0.4
    }
}
