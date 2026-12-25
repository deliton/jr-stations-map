package net.sakurabit.japanstationmap.feature.map

import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.ClipOp
import androidx.compose.ui.graphics.Matrix
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.LocalHoldsMotion
import net.sakurabit.japanstationmap.core.design.reduceMotion

@Composable
fun ShinkansenWindLayer(
    motion: ShinkansenMotion,
    modifier: Modifier = Modifier,
) {
    val scene = motion.scene
    if (scene.routes.isEmpty() || !scene.isClose) return
    val density = LocalDensity.current.density
    val paths = remember(scene.routes, density) { WindPaths.of(scene.routes, density) }
    val holes = remember(scene.holes, density) { WindPaths.holes(scene.holes, density) }
    val pattern = remember(density) { ShinkansenWind.pattern.map { (it * density).toFloat() }.toFloatArray() }
    val color = JRColor.ShinkansenWind.color
    val phase = windPhase()
    Canvas(modifier.fillMaxSize().clearAndSetSemantics {}) {
        val flow = PathEffect.dashPathEffect(pattern, phase() * (ShinkansenWind.period * density).toFloat())
        val stroke = Stroke(ShinkansenWind.WIDTH.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round, pathEffect = flow)
        withTransform({ transform(WindPaths.matrix(motion.drift, density)) }) {
            clipPath(holes, ClipOp.Difference) {
                for (path in paths) drawPath(path, color, ShinkansenWind.OPACITY.toFloat(), stroke)
            }
        }
    }
}

@Composable
private fun windPhase(): () -> Float {
    if (reduceMotion() || LocalHoldsMotion.current) return { 0f }
    val phase =
        rememberInfiniteTransition(label = "wind").animateFloat(
            initialValue = 1f,
            targetValue = 0f,
            animationSpec = infiniteRepeatable(tween((ShinkansenWind.SECONDS * 1000).toInt(), easing = LinearEasing)),
            label = "wind",
        )
    return { phase.value }
}

object WindPaths {
    fun of(
        routes: List<List<PlanePoint>>,
        density: Float,
    ): List<Path> = routes.map { path(ShinkansenRoute.beside(it, ShinkansenWind.OFFSET), density) }

    fun holes(
        holes: List<ShinkansenHole>,
        density: Float,
    ): Path =
        Path().apply {
            for (hole in holes) addRoundRect(rounded(hole.box, hole.corner, density))
        }

    fun matrix(
        drift: Affine,
        density: Float,
    ): Matrix =
        Matrix().apply {
            values[Matrix.ScaleX] = drift.a.toFloat()
            values[Matrix.SkewY] = drift.b.toFloat()
            values[Matrix.SkewX] = drift.c.toFloat()
            values[Matrix.ScaleY] = drift.d.toFloat()
            values[Matrix.TranslateX] = (drift.tx * density).toFloat()
            values[Matrix.TranslateY] = (drift.ty * density).toFloat()
        }

    private fun path(
        route: List<PlanePoint>,
        density: Float,
    ): Path =
        Path().apply {
            route.forEachIndexed { index, point ->
                val x = (point.x * density).toFloat()
                val y = (point.y * density).toFloat()
                if (index == 0) moveTo(x, y) else lineTo(x, y)
            }
        }
}
