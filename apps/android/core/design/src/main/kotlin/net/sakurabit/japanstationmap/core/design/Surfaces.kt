package net.sakurabit.japanstationmap.core.design

import android.graphics.Bitmap
import android.graphics.BlurMaskFilter
import androidx.compose.foundation.border
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.draw.dropShadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.toRect
import androidx.compose.ui.graphics.Canvas
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathFillType
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.asAndroidBitmap
import androidx.compose.ui.graphics.drawscope.ContentDrawScope
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.node.DrawModifierNode
import androidx.compose.ui.node.ModifierNodeElement
import androidx.compose.ui.node.invalidateDraw
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import kotlin.math.ceil
import androidx.compose.ui.geometry.Size as DrawSize

data class JRShadow(
    val color: Color,
    val blur: Dp,
    val offsetY: Dp,
) {
    companion object {
        val pin = JRShadow(Color.Black.copy(alpha = 0.45f), blur = 8.dp, offsetY = 4.dp)
        val callout = JRShadow(Color.Black.copy(alpha = 0.5f), blur = 24.dp, offsetY = 8.dp)
        val hub = JRShadow(Color.Black.copy(alpha = 0.5f), blur = 14.dp, offsetY = 6.dp)
        val now = JRShadow(JRColor.LineKyotoEnd.resolve(false).copy(alpha = 0.45f), blur = 12.dp, offsetY = 4.dp)
        val timeline = JRShadow(JRColor.TimelineGlow.resolve(false), blur = 12.dp, offsetY = 0.dp)
    }
}

private const val SIGMA_PER_RADIUS = 0.57735f
private const val SIGMA_OFFSET = 0.5f

fun Modifier.jrShadow(
    shadow: JRShadow,
    shape: Shape,
): Modifier =
    dropShadow(shape) {
        radius = blurRadius(shadow.blur.toPx())
        color = shadow.color
        offset = Offset(0f, shadow.offsetY.toPx())
    }

fun Modifier.ringShadow(
    shadow: JRShadow,
    width: Dp,
): Modifier = jrShadow(shadow, RingShape(width))

private data class RingShape(
    val width: Dp,
) : Shape {
    override fun createOutline(
        size: DrawSize,
        layoutDirection: LayoutDirection,
        density: Density,
    ): Outline {
        val inset = with(density) { width.toPx() }
        val whole = size.toRect()
        return Outline.Generic(
            Path().apply {
                fillType = PathFillType.EvenOdd
                addOval(whole)
                addOval(whole.deflate(inset))
            },
        )
    }
}

fun Modifier.castShadow(
    shadow: JRShadow,
    content: Any,
): Modifier = this then CastShadowElement(shadow, content)

private data class CastShadowElement(
    val shadow: JRShadow,
    val content: Any,
) : ModifierNodeElement<CastShadowNode>() {
    override fun create(): CastShadowNode = CastShadowNode(shadow)

    override fun update(node: CastShadowNode) = node.change(shadow)
}

private class CastShadowNode(
    private var shadow: JRShadow,
) : Modifier.Node(),
    DrawModifierNode {
    private var silhouette: Silhouette? = null

    fun change(newShadow: JRShadow) {
        shadow = newShadow
        silhouette = null
        invalidateDraw()
    }

    override fun ContentDrawScope.draw() {
        val current = silhouette?.takeIf { it.size == size } ?: silhouette().also { silhouette = it }
        val paint = android.graphics.Paint().apply { color = shadow.color.toArgb() }
        val top = current.top + shadow.offsetY.toPx()
        drawContext.canvas.nativeCanvas.drawBitmap(current.image, current.left, top, paint)
        drawContent()
    }

    private fun ContentDrawScope.silhouette(): Silhouette {
        val picture = ImageBitmap(ceil(size.width).toInt(), ceil(size.height).toInt())
        val screen = drawContext.canvas
        drawContext.canvas = Canvas(picture)
        drawContent()
        drawContext.canvas = screen
        val blur = blurRadius(shadow.blur.toPx())
        val mask = android.graphics.Paint()
        if (blur > 0) mask.maskFilter = BlurMaskFilter(blur, BlurMaskFilter.Blur.NORMAL)
        val offset = IntArray(2)
        val image = picture.asAndroidBitmap().extractAlpha(mask, offset)
        return Silhouette(size, image, offset[0].toFloat(), offset[1].toFloat())
    }
}

private class Silhouette(
    val size: DrawSize,
    val image: Bitmap,
    val left: Float,
    val top: Float,
)

private fun blurRadius(blur: Float): Float = maxOf(0f, (blur / 2 - SIGMA_OFFSET) / SIGMA_PER_RADIUS)

fun Modifier.innerBorder(
    width: Dp,
    color: Color,
    shape: Shape,
): Modifier = border(width, color, shape)

fun Modifier.bottomDivider(color: Color): Modifier =
    drawWithContent {
        drawContent()
        drawBottomLine(color)
    }

private fun ContentDrawScope.drawBottomLine(color: Color) {
    val thickness = 1.dp.toPx()
    drawRect(color, Offset(0f, size.height - thickness), DrawSize(size.width, thickness))
}
