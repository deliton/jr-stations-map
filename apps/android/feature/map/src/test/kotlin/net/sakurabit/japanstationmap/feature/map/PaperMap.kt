package net.sakurabit.japanstationmap.feature.map

import android.graphics.PointF
import android.os.Handler
import android.os.Looper
import android.view.View
import android.view.ViewGroup
import androidx.core.view.children
import org.maplibre.android.camera.CameraPosition
import org.maplibre.android.geometry.LatLng
import org.maplibre.android.maps.MapView
import org.maplibre.android.snapshotter.MapSnapshotter
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements
import org.robolectric.annotation.RealObject
import org.robolectric.util.ReflectionHelpers

@Implements(MapSnapshotter::class, isInAndroidSdk = false)
class ClosedCamera {
    @RealObject
    private lateinit var real: MapSnapshotter

    @Implementation
    fun nativeStart() {
        starts += 1
        ReflectionHelpers.callInstanceMethod<Unit>(
            real,
            "onSnapshotFailed",
            ReflectionHelpers.ClassParameter.from(String::class.java, "offline")
        )
    }

    companion object {
        var starts = 0
    }
}

@Implements(className = "org.maplibre.android.maps.NativeMapView", isInAndroidSdk = false)
class PaperMap {
    @RealObject
    private lateinit var real: Any

    @Implementation
    fun nativeJumpTo(
        bearing: Double,
        latitude: Double,
        longitude: Double,
        pitch: Double,
        zoom: Double,
        padding: DoubleArray?
    ) {
        look(LatLng(latitude, longitude), doubleArrayOf(zoom, bearing, pitch), padding)
    }

    @Implementation
    fun nativeEaseTo(
        bearing: Double,
        latitude: Double,
        longitude: Double,
        duration: Long,
        pitch: Double,
        zoom: Double,
        padding: DoubleArray?,
        easing: Boolean
    ) {
        glides += duration
        look(LatLng(latitude, longitude), doubleArrayOf(zoom, bearing, pitch), padding)
    }

    @Implementation
    fun nativeGetCameraPosition(): CameraPosition = camera

    @Implementation
    fun nativeSetStyleJson(style: String) {
        styles += style
        Handler(Looper.getMainLooper()).post {
            ReflectionHelpers.callInstanceMethod<Unit>(real, "onDidFinishLoadingStyle")
        }
    }

    @Implementation
    fun nativePixelForLatLng(latitude: Double, longitude: Double): PointF = PointF(
        (longitude - checkNotNull(camera.target).longitude).toFloat(),
        (latitude - checkNotNull(camera.target).latitude).toFloat()
    )

    companion object {
        var camera: CameraPosition = CameraPosition.DEFAULT
        val styles = mutableListOf<String>()
        val glides = mutableListOf<Long>()
        fun open(root: View): MapView? {
            val view = find(root)
            view?.let { ReflectionHelpers.callInstanceMethod<Unit>(it, "onSurfaceCreated") }
            return view
        }

        private fun find(root: View): MapView? =
            root as? MapView ?: (root as? ViewGroup)?.children?.firstNotNullOfOrNull(::find)

        fun clear() {
            camera = CameraPosition.DEFAULT
            styles.clear()
            glides.clear()
        }

        private fun look(target: LatLng, turn: DoubleArray, padding: DoubleArray?) {
            val kept = target.takeUnless { it.latitude.isNaN() } ?: camera.target
            val (zoom, bearing, pitch) = turn
            camera =
                CameraPosition
                    .Builder()
                    .target(kept)
                    .zoom(if (zoom.isNaN()) camera.zoom else zoom)
                    .bearing(if (bearing.isNaN()) camera.bearing else bearing)
                    .tilt(if (pitch.isNaN()) camera.tilt else pitch)
                    .padding(padding ?: camera.padding)
                    .build()
        }
    }
}
