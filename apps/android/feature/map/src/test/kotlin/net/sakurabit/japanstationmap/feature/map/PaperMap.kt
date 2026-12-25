package net.sakurabit.japanstationmap.feature.map

import android.graphics.PointF
import android.os.Handler
import android.os.Looper
import android.view.TextureView
import android.view.View
import android.view.ViewGroup
import androidx.core.view.children
import org.junit.Assert.assertTrue
import org.maplibre.android.camera.CameraPosition
import org.maplibre.android.camera.CameraUpdate
import org.maplibre.android.geometry.LatLng
import org.maplibre.android.maps.MapLibreMap
import org.maplibre.android.maps.MapView
import org.maplibre.android.snapshotter.MapSnapshotter
import org.robolectric.annotation.ClassName
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements
import org.robolectric.annotation.RealObject
import org.robolectric.util.ReflectionHelpers
import org.robolectric.util.ReflectionHelpers.ClassParameter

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
            ClassParameter.from(String::class.java, "offline")
        )
    }

    companion object {
        var starts = 0
    }
}

@Implements(
    className = "org.maplibre.android.maps.renderer.textureview.GLTextureViewRenderThread",
    isInAndroidSdk = false
)
class PaperInk : PaperPress() {
    @Implementation
    @Suppress("FunctionName", "UNUSED_PARAMETER", "ktlint:standard:function-naming")
    fun __constructor__(
        view: TextureView,
        @ClassName("org.maplibre.android.maps.renderer.textureview.TextureViewMapRenderer") renderer: Any
    ) = Unit

    @Implementation
    fun run() = Unit
}

@Implements(
    className = "org.maplibre.android.maps.renderer.textureview.TextureViewRenderThread",
    isInAndroidSdk = false
)
open class PaperPress {
    @Implementation
    fun waitForEmpty() = Unit

    @Implementation
    fun onDestroy() = Unit
}

@Implements(className = "org.maplibre.android.maps.Transform", isInAndroidSdk = false)
class PaperGlide {
    @RealObject
    private lateinit var real: Any

    @Implementation
    fun easeCamera(
        map: MapLibreMap,
        update: CameraUpdate,
        millis: Int,
        isEased: Boolean,
        callback: MapLibreMap.CancelableCallback?
    ) {
        assertTrue(isEased)
        PaperMap.glides += millis
        ReflectionHelpers.callInstanceMethod<Unit>(
            real,
            "moveCamera",
            ClassParameter.from(MapLibreMap::class.java, map),
            ClassParameter.from(CameraUpdate::class.java, update),
            ClassParameter.from(MapLibreMap.CancelableCallback::class.java, callback)
        )
    }
}

@Implements(className = "org.maplibre.android.maps.NativeMapView", isInAndroidSdk = false)
class PaperMap {
    @RealObject
    private lateinit var real: Any

    @Implementation
    fun jumpTo(target: LatLng, zoom: Double, pitch: Double, bearing: Double, padding: DoubleArray?) {
        camera =
            CameraPosition
                .Builder(camera)
                .target(target)
                .zoom(zoom)
                .tilt(pitch)
                .bearing(bearing)
                .padding(padding ?: camera.padding)
                .build()
    }

    @Implementation
    fun setZoom(zoom: Double, focus: PointF, millis: Long) {
        camera = CameraPosition.Builder(camera).zoom(zoom).build()
    }

    @Implementation
    fun setBearing(bearing: Double, x: Double, y: Double, millis: Long) {
        camera = CameraPosition.Builder(camera).bearing(bearing).build()
    }

    @Implementation
    fun getBearing(): Double = camera.bearing

    @Implementation
    fun getZoom(): Double = camera.zoom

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
        val glides = mutableListOf<Int>()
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
    }
}
