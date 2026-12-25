package net.sakurabit.japanstationmap.feature.map

import android.content.Context
import androidx.compose.animation.core.Animatable
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.clearAndSetSemantics
import kotlin.coroutines.resume
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.design.Motion
import net.sakurabit.japanstationmap.core.design.isDarkMode
import net.sakurabit.japanstationmap.core.design.isJapanese
import org.maplibre.android.MapLibre
import org.maplibre.android.camera.CameraPosition
import org.maplibre.android.geometry.LatLng
import org.maplibre.android.maps.Style
import org.maplibre.android.snapshotter.MapSnapshotter

data class GroundShot(
    val center: Coordinate,
    val zoom: Double,
    val width: Int,
    val height: Int,
    val pixelRatio: Float,
    val isDark: Boolean,
    val isJapanese: Boolean
) {
    val isEmpty: Boolean get() = width <= 0 || height <= 0
}

@Composable
fun GroundMap(center: Coordinate, zoom: Double, modifier: Modifier = Modifier) {
    val context = LocalContext.current
    val density = LocalDensity.current.density
    val isDark = isDarkMode()
    val isJapanese = isJapanese()
    BoxWithConstraints(modifier.background(Color(MapPalette.land(isDark))).clearAndSetSemantics {}) {
        val shot =
            GroundShot(
                center = center,
                zoom = zoom,
                width = (constraints.maxWidth / density).toInt(),
                height = (constraints.maxHeight / density).toInt(),
                pixelRatio = density,
                isDark = isDark,
                isJapanese = isJapanese
            )
        GroundPicture(shot) { GroundCamera.shoot(context, it) }
    }
}

@Composable
fun GroundPicture(shot: GroundShot, modifier: Modifier = Modifier, shoot: suspend (GroundShot) -> ImageBitmap?) {
    var picture by remember { mutableStateOf<ImageBitmap?>(null) }
    val shown = remember { Animatable(0f) }
    val camera by rememberUpdatedState(shoot)
    LaunchedEffect(shot) {
        if (shot.isEmpty) return@LaunchedEffect
        val next = camera(shot) ?: return@LaunchedEffect
        picture = next
        android.util.Log.i("GroundLab", "fading ${shown.value}")
        shown.animateTo(1f, Motion.fade())
        android.util.Log.i("GroundLab", "shown ${shown.value}")
    }
    picture?.let {
        Image(
            bitmap = it,
            contentDescription = null,
            modifier = modifier.graphicsLayer { alpha = shown.value },
            contentScale = ContentScale.FillBounds
        )
    }
}

object GroundCamera {
    suspend fun shoot(context: Context, shot: GroundShot): ImageBitmap? {
        val style =
            withContext(Dispatchers.IO) { MapStyle.ground(MapStyle.read(context, shot.isDark, shot.isJapanese)) }
        return withContext(Dispatchers.Main) { develop(context, options(shot, style)) }
    }

    fun options(shot: GroundShot, style: String): MapSnapshotter.Options {
        val camera =
            CameraPosition
                .Builder()
                .target(LatLng(shot.center.latitude, shot.center.longitude))
                .zoom(shot.zoom)
                .build()
        return MapSnapshotter
            .Options(shot.width, shot.height)
            .withPixelRatio(shot.pixelRatio)
            .withStyleBuilder(Style.Builder().fromJson(style))
            .withCameraPosition(camera)
            .withLogo(false)
            .withAttribution(false)
    }

    private suspend fun develop(context: Context, options: MapSnapshotter.Options): ImageBitmap? {
        MapLibre.getInstance(context)
        val camera = MapSnapshotter(context, options)
        return suspendCancellableCoroutine { waiting ->
            android.util.Log.i(
                "GroundLab",
                "start $options ${options.width}x${options.height} ${options.cameraPosition}"
            )
            waiting.invokeOnCancellation {
                android.util.Log.i("GroundLab", "cancel $options")
                camera.cancel()
            }
            camera.start({
                android.util.Log.i("GroundLab", "ready $options ${it.bitmap.width}x${it.bitmap.height} " +
                    (0 until 20).map { step -> "%08x".format(it.bitmap.getPixel(step * it.bitmap.width / 20, step * it.bitmap.height / 20)) })
                waiting.resume(it.bitmap.asImageBitmap())
            }, {
                android.util.Log.i("GroundLab", "failed $options $it")
                waiting.resume(null)
            })
        }
    }
}
