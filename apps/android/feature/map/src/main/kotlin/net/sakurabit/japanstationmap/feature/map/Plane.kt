package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.PlanePoint
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

operator fun PlanePoint.plus(other: PlanePoint) = PlanePoint(x + other.x, y + other.y)

operator fun PlanePoint.minus(other: PlanePoint) = PlanePoint(x - other.x, y - other.y)

operator fun PlanePoint.times(size: Double) = PlanePoint(x * size, y * size)

operator fun PlanePoint.div(size: Double) = PlanePoint(x / size, y / size)

val PlanePoint.length: Double
    get() = hypot(x, y)

data class PlaneBox(
    val left: Double,
    val top: Double,
    val width: Double,
    val height: Double,
) {
    val right: Double get() = left + width
    val bottom: Double get() = top + height
    val middle: PlanePoint get() = PlanePoint(left + width / 2, top + height / 2)
    val isEmpty: Boolean get() = width <= 0 || height <= 0

    fun moved(by: PlanePoint) = copy(left = left + by.x, top = top + by.y)

    fun inset(
        across: Double,
        down: Double = across,
    ) = PlaneBox(left + across, top + down, width - 2 * across, height - 2 * down)

    fun meets(other: PlaneBox): Boolean =
        left < other.right && other.left < right && top < other.bottom && other.top < bottom

    fun holds(point: PlanePoint): Boolean = point.x >= left && point.x < right && point.y >= top && point.y < bottom

    companion object {
        val none = PlaneBox(0.0, 0.0, 0.0, 0.0)

        fun around(points: List<PlanePoint>): PlaneBox {
            val left = points.minOf { it.x }
            val top = points.minOf { it.y }
            return PlaneBox(left, top, points.maxOf { it.x } - left, points.maxOf { it.y } - top)
        }
    }
}

data class Affine(
    val a: Double,
    val b: Double,
    val c: Double,
    val d: Double,
    val tx: Double,
    val ty: Double,
) {
    val isIdentity: Boolean get() = this == identity
    val area: Double get() = a * d - b * c

    fun apply(point: PlanePoint) = PlanePoint(a * point.x + c * point.y + tx, b * point.x + d * point.y + ty)

    fun apply(box: PlaneBox): PlaneBox =
        PlaneBox.around(
            listOf(
                PlanePoint(box.left, box.top),
                PlanePoint(box.right, box.top),
                PlanePoint(box.left, box.bottom),
                PlanePoint(box.right, box.bottom),
            ).map(::apply),
        )

    fun then(next: Affine) =
        Affine(
            a = a * next.a + b * next.c,
            b = a * next.b + b * next.d,
            c = c * next.a + d * next.c,
            d = c * next.b + d * next.d,
            tx = tx * next.a + ty * next.c + next.tx,
            ty = tx * next.b + ty * next.d + next.ty,
        )

    fun inverted(): Affine =
        Affine(
            a = d / area,
            b = -b / area,
            c = -c / area,
            d = a / area,
            tx = (c * ty - d * tx) / area,
            ty = (b * tx - a * ty) / area,
        )

    companion object {
        val identity = Affine(1.0, 0.0, 0.0, 1.0, 0.0, 0.0)

        fun moving(by: PlanePoint) = identity.copy(tx = by.x, ty = by.y)

        fun scaling(size: Double) = identity.copy(a = size, d = size)

        fun turning(radians: Double) = Affine(cos(radians), sin(radians), -sin(radians), cos(radians), 0.0, 0.0)
    }
}

fun clamped(
    value: Double,
    low: Double,
    high: Double,
): Double = min(max(value, low), high)

fun spread(
    width: Double,
    height: Double,
    radians: Double,
): Pair<Double, Double> {
    val across = abs(cos(radians))
    val along = abs(sin(radians))
    return Pair(width * across + height * along, width * along + height * across)
}
