package net.sakurabit.japanstationmap.feature.places

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.util.Size
import androidx.core.graphics.createBitmap
import java.io.ByteArrayOutputStream

object DrawnPhoto {
    val tall = Size(300, 600)
    val landscape = Size(400, 300)
    val wide = Size(600, 120)
    private val shapes = listOf(tall, landscape, wide)
    private val sky = Color.rgb(74, 115, 158)
    private val frame = Color.rgb(232, 84, 69)
    private val sun = Color.rgb(250, 219, 140)
    private const val QUALITY = 100

    fun url(size: Size): String = "file:///drawn/${size.width}x${size.height}.png"

    fun size(url: String): Size {
        val sides = url.substringAfterLast('/').substringBeforeLast('.').split("x").mapNotNull { it.toIntOrNull() }
        if (sides.size == 2) return Size(sides[0], sides[1])
        return shapes[url.encodeToByteArray().sumOf { it.toInt() and 0xFF } % shapes.size]
    }

    fun fetch(url: String): ByteArray = ByteArrayOutputStream().use { stream ->
        drawing(size(url)).compress(Bitmap.CompressFormat.PNG, QUALITY, stream)
        stream.toByteArray()
    }

    fun drawing(size: Size): Bitmap {
        val bitmap = createBitmap(size.width, size.height)
        val canvas = Canvas(bitmap)
        val side = minOf(size.width, size.height).toFloat()
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        canvas.drawColor(sky)
        paint.color = frame
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = side / 10
        canvas.drawRect(RectF(0f, 0f, size.width.toFloat(), size.height.toFloat()), paint)
        paint.color = sun
        paint.style = Paint.Style.FILL
        canvas.drawCircle(size.width / 2f, size.height / 2f, side * 0.3f, paint)
        return bitmap
    }
}
