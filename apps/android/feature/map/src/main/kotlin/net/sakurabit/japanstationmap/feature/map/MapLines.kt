package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.LineDetail
import net.sakurabit.japanstationmap.core.data.LineKind
import net.sakurabit.japanstationmap.core.data.LinePath
import net.sakurabit.japanstationmap.core.design.LineColor

data class ShadedLine(
    val path: LinePath,
    val shades: List<Shade>,
) {
    val id: String get() = path.id
    val isExpress: Boolean get() = path.kind == LineKind.Shinkansen
    val plain: Tint get() = if (isExpress) ShinkansenSilver.onCasing(ShinkansenSilver.TURN) else LinePaint.base(path)
    val pieces: List<ShadedPiece> by lazy { ShadedTrack.pieces(path.coordinates, shades, plain) }

    fun spread(spread: LaneSpread): ShadedLine {
        if (path.lanes.isEmpty()) return this
        val moved =
            path.copy(
                id = "${path.id} ${spread.spacing}",
                coordinates = spread.apply(path.coordinates, path.lanes),
                lanes = emptyList(),
            )
        return copy(path = moved)
    }
}

object LinePaint {
    fun base(path: LinePath): Tint = LineColor.rgb(path.colorHex).let { Tint(it.red, it.green, it.blue) }

    fun shaded(
        path: LinePath,
        detail: LineDetail,
    ): ShadedLine {
        val wave = LineWave.fitting(detail) ?: return ShadedLine(path, emptyList())
        if (path.kind == LineKind.Shinkansen) {
            return ShadedLine(path, wave.shades(path.coordinates) { ShinkansenSilver.onCasing(1 - it) })
        }
        return ShadedLine(path, wave.shades(path.coordinates, LineTint.of(base(path))::color))
    }
}

data class LineShelf(
    val laned: List<ShadedLine> = emptyList(),
    val spread: LaneSpread = LaneSpread(0.0),
    val lines: List<ShadedLine> = emptyList(),
) {
    fun holding(
        found: List<LinePath>,
        detail: LineDetail,
        known: Map<String, ShadedLine>,
    ): LineShelf {
        val shaded = found.map { known[it.id] ?: LinePaint.shaded(it, detail) }
        val isNear = detail == LineDetail.Near
        return copy(laned = if (isNear) shaded else emptyList(), lines = shaded)
    }

    fun spreading(
        scale: Double,
        latitude: Double,
        isNew: Boolean = false,
    ): LineShelf {
        val fitting = spread.following(scale, latitude)
        if (laned.isEmpty() || (fitting == spread && !isNew)) return this
        return copy(spread = fitting, lines = laned.map { it.spread(fitting) })
    }
}
