package net.sakurabit.japanstationmap.core.design

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.geometry.toRect
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp

data class ContinuousShape(
    val radius: Dp,
    val bottomRadius: Dp = radius,
) : Shape {
    override fun createOutline(
        size: Size,
        layoutDirection: LayoutDirection,
        density: Density,
    ): Outline {
        val radii = with(density) { CornerRadii(top = radius.toPx(), bottom = bottomRadius.toPx()) }
        return Outline.Generic(continuousPath(size.toRect(), radii))
    }

    fun inset(by: Dp): ContinuousShape =
        ContinuousShape(maxOf(radius - by, 0.dp), maxOf(bottomRadius - by, 0.dp))
}

data class CornerRadii(
    val top: Float,
    val bottom: Float = top,
)

fun continuousPath(
    box: Rect,
    radii: CornerRadii,
): Path {
    val path = Path()
    val corners =
        listOf(
            Corner(box.topLeft, Offset(0f, 1f), Offset(1f, 0f)) to radii.top,
            Corner(box.topRight, Offset(-1f, 0f), Offset(0f, 1f)) to radii.top,
            Corner(box.bottomRight, Offset(0f, -1f), Offset(-1f, 0f)) to radii.bottom,
            Corner(box.bottomLeft, Offset(1f, 0f), Offset(0f, -1f)) to radii.bottom,
        )
    val half = box.minDimension / 2
    corners.forEachIndexed { index, (corner, radius) ->
        corner.addTo(path, minOf(radius, half), half, isFirst = index == 0)
    }
    path.close()
    return path
}

private data class Corner(
    val vertex: Offset,
    val incoming: Offset,
    val outgoing: Offset,
) {
    fun addTo(
        path: Path,
        radius: Float,
        half: Float,
        isFirst: Boolean,
    ) {
        val points = CornerCurve.points(radius, half).map { vertex + incoming * it.x + outgoing * it.y }
        if (isFirst) path.moveTo(points[0].x, points[0].y) else path.lineTo(points[0].x, points[0].y)
        for (step in 1 until points.size step 3) {
            path.cubicTo(
                points[step].x,
                points[step].y,
                points[step + 1].x,
                points[step + 1].y,
                points[step + 2].x,
                points[step + 2].y,
            )
        }
    }
}

private object CornerCurve {
    private const val REACH = 1.52866483f

    private val smooth =
        listOf(
            Offset(1.52866483f, 0f),
            Offset(1.08849323f, 0f),
            Offset(0.86840689f, 0f),
            Offset(0.63149399f, 0.07491100f),
            Offset(0.37282392f, 0.16905899f),
            Offset(0.16906013f, 0.37282401f),
            Offset(0.07491100f, 0.63149399f),
            Offset(0f, 0.86840701f),
            Offset(0f, 1.08849299f),
            Offset(0f, 1.52866483f),
        )

    private val circular =
        listOf(
            Offset(1f, 0f),
            Offset(0.86975f, 0f),
            Offset(0.74075f, 0.02545f),
            Offset(0.62025f, 0.07491f),
            Offset(0.37287f, 0.17646f),
            Offset(0.17646f, 0.37287f),
            Offset(0.07491f, 0.62025f),
            Offset(0.02545f, 0.74075f),
            Offset(0f, 0.86975f),
            Offset(0f, 1f),
        )

    fun points(
        radius: Float,
        half: Float,
    ): List<Offset> {
        if (radius <= 0f) return List(smooth.size) { Offset.Zero }
        val smoothing = ((half / radius - 1) / (REACH - 1)).coerceIn(0f, 1f)
        return smooth.zip(circular) { full, plain -> (plain + (full - plain) * smoothing) * radius }
    }
}
