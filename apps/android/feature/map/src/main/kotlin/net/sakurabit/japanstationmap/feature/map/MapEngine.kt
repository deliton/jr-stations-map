package net.sakurabit.japanstationmap.feature.map

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.PlanePoint
import org.maplibre.android.camera.CameraPosition
import org.maplibre.android.camera.CameraUpdateFactory
import org.maplibre.android.geometry.LatLng
import org.maplibre.android.maps.MapLibreMap
import org.maplibre.android.maps.MapLibreMap.OnCameraMoveStartedListener
import org.maplibre.android.maps.Style
import kotlin.math.log2
import kotlin.math.pow

object MapCamera {
    const val TILE = 512.0
    const val FARTHEST = 3.0
    const val CLOSEST = 19.0
    const val GLIDE_MILLIS = 450

    fun position(
        sight: MapSight,
        window: MapWindow,
        density: Double,
    ): CameraPosition =
        CameraPosition
            .Builder()
            .target(LatLng(sight.center.latitude, sight.center.longitude))
            .zoom(log2(sight.scale / TILE))
            .bearing(sight.heading)
            .tilt(sight.pitch)
            .padding(window.left * density, window.top * density, window.right * density, window.bottom * density)
            .build()

    fun sight(position: CameraPosition): MapSight? {
        val target = position.target ?: return null
        return MapSight(
            center = Coordinate(target.latitude, target.longitude),
            scale = TILE * 2.0.pow(position.zoom),
            heading = position.bearing,
            pitch = position.tilt,
        )
    }
}

class MapEngine(
    private val scene: MapScene,
    private val density: Double,
) {
    var painter by mutableStateOf<MapPainter?>(null)
        private set
    var settles by mutableStateOf<MapSight?>(null)
        private set
    private var map: MapLibreMap? = null
    private var shownMove: MapMove? = null
    private var style: String? = null

    fun open(map: MapLibreMap) {
        this.map = map
        map.uiSettings.apply {
            isLogoEnabled = false
            isAttributionEnabled = false
            isCompassEnabled = false
        }
        map.setMinZoomPreference(MapCamera.FARTHEST)
        map.setMaxZoomPreference(MapCamera.CLOSEST)
        map.addOnCameraMoveStartedListener { reason ->
            if (reason == OnCameraMoveStartedListener.REASON_API_GESTURE) scene.locator.isMovedByHand = true
        }
        map.addOnCameraMoveListener(::follow)
        map.addOnCameraIdleListener {
            follow()
            settles = scene.sight
        }
        fit(scene.window)
        style?.let(::dress)
    }

    fun dress(style: String) {
        this.style = style
        painter = null
        map?.setStyle(Style.Builder().fromJson(style)) { painter = MapPainter(StylePaper(it)) }
    }

    fun fit(window: MapWindow) {
        val map = map ?: return
        if (!window.isReady) return
        val sight = scene.sight ?: return go(scene.locator.move)
        map.moveCamera(CameraUpdateFactory.newCameraPosition(MapCamera.position(sight, window, density)))
        follow()
        settles = scene.sight
    }

    fun go(move: MapMove) {
        val map = map ?: return
        if (move == shownMove || !scene.window.isReady) return
        shownMove = move
        val sight = MapSight.showing(move.region, scene.window.open)
        val update = CameraUpdateFactory.newCameraPosition(MapCamera.position(sight, scene.window, density))
        if (move.glides) map.easeCamera(update, MapCamera.GLIDE_MILLIS) else map.moveCamera(update)
        follow()
    }

    fun faceNorth() {
        map?.easeCamera(CameraUpdateFactory.bearingTo(0.0), MapCamera.GLIDE_MILLIS)
    }

    private fun follow() {
        val map = map ?: return
        val sight = MapCamera.sight(map.cameraPosition) ?: return
        scene.follow(sight, if (sight.pitch < 1) null else ::seen)
    }

    private fun seen(place: Coordinate): PlanePoint? {
        val point = map?.projection?.toScreenLocation(LatLng(place.latitude, place.longitude)) ?: return null
        return PlanePoint(point.x / density, point.y / density)
    }
}
