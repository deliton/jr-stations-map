package net.sakurabit.japanstationmap.feature.map

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlinx.coroutines.delay
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LineDetail
import net.sakurabit.japanstationmap.core.data.PlanePoint
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.sqrt
import kotlin.time.Duration
import kotlin.time.Duration.Companion.milliseconds

data class MapCover(
    val place: Coordinate,
    val box: PlaneBox,
    val corner: Double,
) {
    fun placed(project: (Coordinate) -> PlanePoint?): PlaneBox? = project(place)?.let(box::moved)

    companion object {
        fun circle(
            place: Coordinate,
            radius: Double,
            lift: Double = 0.0,
        ) = MapCover(place, PlaneBox(-radius, -radius - lift, 2 * radius, 2 * radius), radius)
    }
}

data class ShinkansenHole(
    val box: PlaneBox,
    val corner: Double,
)

data class ShinkansenScene(
    val routes: List<List<PlanePoint>> = emptyList(),
    val holes: List<ShinkansenHole> = emptyList(),
    val isClose: Boolean = true,
)

class ShinkansenMotion {
    var scene by mutableStateOf(ShinkansenScene())
        private set
    var drift by mutableStateOf(Affine.identity)
        private set
    private var area = PlaneBox(0.0, 0.0, StationMapDefaults.size.width, StationMapDefaults.size.height)
    private var tracks = emptyList<ShinkansenPiece>()
    private var trackIds = emptyList<String>()
    private var detail = LineDetail.Near
    private var covers = emptyList<MapCover>()
    private var frame: MapFrame? = null

    val middle: PlanePoint get() = area.middle
    val isRunning: Boolean get() = tracks.isNotEmpty()

    fun fit(area: PlaneBox) {
        if (area == this.area || area.isEmpty) return
        this.area = area
        draw()
    }

    fun show(
        lines: List<ExpressPath>,
        detail: LineDetail,
        frame: () -> MapFrame?,
    ) {
        load(lines)
        this.detail = detail
        this.frame = if (isRunning) frame() else null
        draw()
    }

    fun follow(
        lines: List<ExpressPath>,
        place: () -> MapFrame?,
    ) {
        val isNew = load(lines)
        if (!isRunning) return clear()
        val next = place()
        val drawn = frame
        val drift = if (next == null || drawn == null || isNew) null else drawn.drift(next)
        if (drift == null || isWorn(drift, middle)) {
            frame = next
            draw()
        } else {
            this.drift = drift
        }
    }

    suspend fun catchUp(
        pause: Duration = PAUSE,
        place: () -> MapFrame?,
    ) {
        repeat(PATIENCE) {
            if (!isRunning || frame != null) return
            frame = place()
            draw()
            if (frame == null) delay(pause)
        }
    }

    fun cover(covers: List<MapCover>) {
        if (covers == this.covers) return
        this.covers = covers
        scene = scene.copy(holes = holes(scene.routes))
    }

    private fun load(lines: List<ExpressPath>): Boolean {
        val names = lines.map { it.id }
        if (names == trackIds) return false
        trackIds = names
        tracks = lines.map { ShinkansenPiece(it.lineId, it.coordinates.map(MapFrame::worldSpot)) }
        return true
    }

    private fun draw() {
        val frame = frame
        if (frame == null || tracks.isEmpty()) return clear()
        val seen = area.inset(-MARGIN)
        val routes = ShinkansenRoute.routes(pieces(seen, frame), seen)
        scene = ShinkansenScene(routes, holes(routes), detail != LineDetail.Overview)
        drift = Affine.identity
    }

    private fun pieces(
        seen: PlaneBox,
        frame: MapFrame,
    ): List<ShinkansenPiece> {
        val around = frame.toWorld.apply(seen)
        return tracks.flatMap { track ->
            ShinkansenRoute.visible(track.points, around).map { stretch ->
                ShinkansenPiece(track.lineId, stretch.map(frame.toScreen::apply))
            }
        }
    }

    private fun clear() {
        scene = ShinkansenScene()
        drift = Affine.identity
    }

    private fun holes(routes: List<List<PlanePoint>>): List<ShinkansenHole> {
        val frame = frame
        if (frame == null || routes.isEmpty()) return emptyList()
        return covers.mapNotNull { cover ->
            val box = cover.box.moved(frame.point(cover.place))
            val reach = hypot(box.width, box.height) / 2 + REACH
            val isNear = routes.any { ShinkansenRoute.passes(it, reach, box.middle) }
            if (isNear) ShinkansenHole(box, cover.corner) else null
        }
    }

    companion object {
        const val MARGIN = 90.0
        const val STRETCH = 1.2
        const val REACH = 20.0
        const val PATIENCE = 50
        val PAUSE = 100.milliseconds

        fun isWorn(
            drift: Affine,
            middle: PlanePoint,
        ): Boolean {
            val size = sqrt(abs(drift.area))
            val moved = ShinkansenRoute.distance(middle, drift.apply(middle))
            return size > STRETCH || size < 1 / STRETCH || moved > MARGIN
        }
    }
}
