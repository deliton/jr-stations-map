package net.sakurabit.japanstationmap.feature.map

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.key
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.graphics.ClipOp
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.design.HaloMotion
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.PulseHalo
import net.sakurabit.japanstationmap.core.design.Pulsing
import net.sakurabit.japanstationmap.core.design.ShinkansenPulse
import net.sakurabit.japanstationmap.core.design.resolved
import net.sakurabit.japanstationmap.core.design.title

@Composable
fun MapOverlay(
    scene: MapScene,
    onSelect: (MapTarget) -> Unit,
    modifier: Modifier = Modifier,
) {
    Box(modifier.fillMaxSize().clipToBounds()) {
        ShinkansenWindLayer(scene.motion)
        PulseLayer(scene)
        PersonHalo(scene)
        StationNodes(scene, onSelect)
        PlaceNodes(scene, onSelect)
    }
}

private fun Modifier.at(
    scene: MapScene,
    place: Coordinate,
): Modifier =
    size(0.dp).graphicsLayer {
        val spot = scene.project(place)
        alpha = if (spot == null) 0f else 1f
        translationX = (spot?.x ?: 0.0).dp.toPx()
        translationY = (spot?.y ?: 0.0).dp.toPx()
    }

@Composable
private fun PulseLayer(scene: MapScene) {
    val marks = scene.marks
    val holes = Path()
    Box(
        Modifier.fillMaxSize().clearAndSetSemantics {}.drawWithContent {
            holes.rewind()
            for (tag in marks.tags) {
                tag.placed(scene::project)?.let { holes.addRoundRect(rounded(it, tag.corner, density)) }
            }
            clipPath(holes, ClipOp.Difference) { this@drawWithContent.drawContent() }
        },
    ) {
        for (station in marks.stations.filter { it.isShinkansenStop }) {
            key(station.id) {
                val isHub = station.id == marks.selected?.id
                Box(Modifier.at(scene, station.place), contentAlignment = Alignment.Center) {
                    val radius = if (isHub) MapSize.HUB / 2 else marks.dot / 2
                    ShinkansenPulse(
                        radius = radius.dp,
                        modifier =
                            Modifier
                                .requiredSize((2 * (radius + PULSE_GAP)).dp)
                                .offset(y = if (isHub) -HubBox.LIFT.dp else 0.dp),
                    )
                }
            }
        }
    }
}

private const val PULSE_GAP = 4.0

fun rounded(
    box: PlaneBox,
    corner: Double,
    density: Float,
): RoundRect =
    RoundRect(
        Rect(
            left = (box.left * density).toFloat(),
            top = (box.top * density).toFloat(),
            right = (box.right * density).toFloat(),
            bottom = (box.bottom * density).toFloat(),
        ),
        CornerRadius((minOf(corner, box.width / 2, box.height / 2) * density).toFloat()),
    )

@Composable
private fun PersonHalo(scene: MapScene) {
    val fix = scene.location?.fix?.takeIf { it.isExact } ?: return
    val label = stringResource(R.string.map_your_location)
    Box(Modifier.at(scene, fix.coordinate), contentAlignment = Alignment.Center) {
        Pulsing(isAnimated = true) {
            PulseHalo(
                color = JRColor.LocationHalo.color,
                motion = HaloMotion(0.55f, 1.9f, 0.55f),
                modifier =
                    Modifier
                        .testTag("map.user")
                        .clearAndSetSemantics { contentDescription = label }
                        .requiredSize(52.dp),
            )
        }
    }
}

@Composable
private fun StationNodes(
    scene: MapScene,
    onSelect: (MapTarget) -> Unit,
) {
    val marks = scene.marks
    val stop = stringResource(R.string.map_shinkansen_stop)
    for (station in marks.stations) {
        key(station.id) {
            Box(Modifier.at(scene, station.place), contentAlignment = Alignment.Center) {
                Box(
                    Modifier
                        .requiredSize(MapSize.HIT.dp)
                        .testTag("map.station.${station.id}")
                        .clearAndSetSemantics {
                            contentDescription = station.title
                            if (station.isShinkansenStop) stateDescription = stop
                            role = Role.Button
                            selected = station.id == marks.selected?.id
                            onClick {
                                onSelect(MapTarget.Station(station.id))
                                true
                            }
                        },
                )
            }
        }
    }
}

@Composable
private fun PlaceNodes(
    scene: MapScene,
    onSelect: (MapTarget) -> Unit,
) {
    val places = scene.places
    for (place in places.pins) {
        key(place.id) {
            val name = place.name.resolved()
            val category = stringResource(place.kind.category.title)
            Box(Modifier.at(scene, place.coordinate), contentAlignment = Alignment.Center) {
                Box(
                    Modifier
                        .requiredSize(MapPinLayout.PIN_WIDTH.dp, MapPinLayout.PIN_HEIGHT.dp)
                        .offset(y = -(MapPinLayout.PIN_HEIGHT / 2).dp)
                        .testTag("map.place.${place.id}")
                        .clearAndSetSemantics {
                            contentDescription = name
                            stateDescription = category
                            role = Role.Button
                            selected = place.id == places.selected?.id
                            onClick {
                                onSelect(MapTarget.Place(place.id))
                                true
                            }
                        },
                )
            }
        }
    }
}
