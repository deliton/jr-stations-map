package net.sakurabit.japanstationmap.feature.places

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.offset
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.PlaceKind
import net.sakurabit.japanstationmap.core.data.PlaceSummary
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.PlaneSize
import net.sakurabit.japanstationmap.core.design.InterchangeHub
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.MapPin
import net.sakurabit.japanstationmap.core.design.MapPinSize
import net.sakurabit.japanstationmap.core.design.MapPlace
import net.sakurabit.japanstationmap.core.design.RailLine
import net.sakurabit.japanstationmap.core.design.icon
import net.sakurabit.japanstationmap.core.design.joinedNames
import net.sakurabit.japanstationmap.core.design.resolved
import kotlin.math.log2

private val casingWidth = 9.dp
private val trackWidth = 6.dp

fun mapPlace(summary: PlaceSummary): MapPlace {
    val kind = PlaceKind.of(summary.category)
    return MapPlace(summary.name, kind.category.icon, kind.layer, summary.id)
}

@Composable
fun ExploreMap(around: ExploreSurroundings, plan: ExploreMapPlan, modifier: Modifier = Modifier) {
    val label = stringResource(R.string.place_map_of, around.station.summary.name.resolved())
    val names = joinedNames(plan.places.map { it.name.resolved() })
    val camera = remember(plan) { plan.camera() }
    Box(
        modifier.fillMaxSize().clipToBounds().testTag("explore.map").clearAndSetSemantics {
            contentDescription = label
            stateDescription = names
        },
    ) {
        LocalStillMap.current(camera, Modifier.fillMaxSize())
        ExploreTracks(around.tracks, plan)
        for (place in plan.places) {
            MapPin(mapPlace(place), MapPinSize.small, Modifier.above(plan.point(place.coordinate)))
        }
        InterchangeHub(
            lines = around.station.lines.map { RailLine.of(it.line) },
            modifier = Modifier.centredOn(plan.frame.station),
        )
    }
}

fun ExploreMapPlan.camera(): StillMapCamera {
    val degreesAcross = scale.coordinate(PlaneSize(1.0, 0.0)).longitude -
        scale.origin.longitude
    return StillMapCamera(center, log2(FULL_TURN / degreesAcross / StillMapCamera.TILE))
}

private const val FULL_TURN = 360.0

@Composable
private fun ExploreTracks(tracks: List<ExploreTrack>, plan: ExploreMapPlan) {
    val casing = JRColor.LineCasing.color
    Canvas(Modifier.fillMaxSize()) {
        val paths = tracks.map { it.line.color to path(it.points, plan) }
        for ((_, path) in paths) drawPath(path, casing, style = rounded(casingWidth))
        for ((color, path) in paths) drawPath(path, color, style = rounded(trackWidth))
    }
}

private fun DrawScope.rounded(width: Dp): Stroke =
    Stroke(width.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round)

private fun DrawScope.path(points: List<Coordinate>, plan: ExploreMapPlan): Path = Path().apply {
    points.forEachIndexed { index, coordinate ->
        val point = plan.point(coordinate)
        val x = point.x.dp.toPx()
        val y = point.y.dp.toPx()
        if (index == 0) moveTo(x, y) else lineTo(x, y)
    }
}

private fun Modifier.above(point: PlanePoint): Modifier = anchored(point, share = 1f)

private fun Modifier.centredOn(point: PlanePoint): Modifier = anchored(point, share = 0.5f)

private fun Modifier.anchored(point: PlanePoint, share: Float): Modifier =
    offset(point.x.dp, point.y.dp).layout { measurable, constraints ->
        val item = measurable.measure(constraints.copy(minWidth = 0, minHeight = 0))
        layout(item.width, item.height) { item.place(-item.width / 2, -(item.height * share).toInt()) }
    }
