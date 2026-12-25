package net.sakurabit.japanstationmap.feature.places

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.PlaceDetail
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.PlaneSize
import net.sakurabit.japanstationmap.core.design.ContinuousShape
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.Radius
import net.sakurabit.japanstationmap.core.design.isDarkMode
import net.sakurabit.japanstationmap.core.design.resolved

private const val MAP_HEIGHT = 180
private const val MARKER = 28
private const val MARKER_TIP = 6

data class MapMarker(val name: String, val point: Coordinate, val tint: Color)

@Composable
fun PlaceMapCard(place: PlaceDetail, stations: List<PlaceStationItem>, modifier: Modifier = Modifier) {
    val label = stringResource(R.string.place_map_of, place.name.resolved())
    PlaceSection(stringResource(R.string.place_map), "map", modifier) {
        BoxWithConstraints(
            Modifier
                .fillMaxWidth()
                .height(MAP_HEIGHT.dp)
                .clip(ContinuousShape(Radius.pt18))
                .clearAndSetSemantics { contentDescription = label }
        ) {
            val size = PlaneSize(maxWidth.value.toDouble(), MAP_HEIGHT.toDouble())
            val camera = remember(place, stations, size) {
                val others = stations.map { it.link.station.coordinate }
                StillMapCamera.showing(PlaceMapFrame.region(place.coordinate, others), size)
            }
            LocalStillMap.current(camera, Modifier.fillMaxSize())
            for (marker in markers(place, stations)) MarkerView(marker, camera.point(marker.point, size))
        }
    }
}

@Composable
private fun markers(place: PlaceDetail, stations: List<PlaceStationItem>): List<MapMarker> {
    val ink = JRColor.Ink.color
    val stops = stations.map { MapMarker(it.link.station.name.resolved(), it.link.station.coordinate, ink) }
    return stops + MapMarker(place.name.resolved(), place.coordinate, JRColor.History.color)
}

@Composable
private fun MarkerView(marker: MapMarker, point: PlanePoint) {
    val glyph = if (marker.tint == JRColor.Ink.color && isDarkMode()) JRColor.InkSurface.color else Color.White
    Box(Modifier.fillMaxSize()) {
        Box(
            Modifier
                .offset((point.x - MARKER / 2).dp, (point.y - MARKER - MARKER_TIP).dp)
                .size(MARKER.dp, (MARKER + MARKER_TIP).dp)
                .drawBehind { balloon(marker.tint, glyph) }
        )
        MarkerName(marker.name, point)
    }
}

private fun DrawScope.balloon(tint: Color, glyph: Color) {
    val radius = size.width / 2
    val tip = Path().apply {
        moveTo(radius - radius * 0.5f, size.width * 0.9f)
        quadraticTo(radius - radius * 0.15f, size.width, radius, size.height)
        quadraticTo(radius + radius * 0.15f, size.width, radius + radius * 0.5f, size.width * 0.9f)
        close()
    }
    drawCircle(tint, radius, Offset(radius, radius))
    drawPath(tip, tint)
    val head = Offset(radius, radius * 0.72f)
    drawCircle(glyph, radius * 0.3f, head)
    drawRect(
        glyph,
        topLeft = Offset(radius - 0.75.dp.toPx(), head.y),
        size = Rect(0f, 0f, 1.5.dp.toPx(), radius * 0.85f).size
    )
}

@Composable
private fun MarkerName(name: String, point: PlanePoint) {
    val isDark = isDarkMode()
    val style = TextStyle(fontSize = 11.sp, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center)
    val place = Modifier.offset(point.x.dp, (point.y + 1).dp).layout { measurable, constraints ->
        val text = measurable.measure(constraints.copy(minWidth = 0, minHeight = 0))
        layout(text.width, text.height) { text.place(-text.width / 2, 0) }
    }
    Box(place, contentAlignment = Alignment.TopCenter) {
        val halo = if (isDark) Color.Black.copy(alpha = 0.7f) else Color.White.copy(alpha = 0.9f)
        val haloWidth = with(LocalDensity.current) { 2.dp.toPx() }
        BasicText(name, style = style.copy(color = halo, drawStyle = Stroke(haloWidth)), maxLines = 1)
        BasicText(name, style = style.copy(color = if (isDark) Color.White else Color.Black), maxLines = 1)
    }
}
