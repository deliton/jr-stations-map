package net.sakurabit.japanstationmap.feature.map

import android.content.Context
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.viewinterop.AndroidView
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.LifecycleOwner
import androidx.lifecycle.compose.LocalLifecycleOwner
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.filterNotNull
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.design.isDarkMode
import net.sakurabit.japanstationmap.core.design.isJapanese
import org.maplibre.android.MapLibre
import org.maplibre.android.maps.MapLibreMapOptions
import org.maplibre.android.maps.MapView

@Composable
fun MapCanvas(
    scene: MapScene,
    engine: MapEngine,
    onTap: (PlanePoint) -> Unit,
    modifier: Modifier = Modifier,
) {
    val view = rememberMapView(engine)
    val density = LocalDensity.current.density
    val tap by rememberUpdatedState(onTap)
    AndroidView(
        factory = { view },
        modifier =
            modifier.testTag("map").pointerInput(Unit) {
                awaitEachGesture {
                    awaitTap()?.let { tap(PlanePoint((it.x / density).toDouble(), (it.y / density).toDouble())) }
                }
            },
    )
    DressMap(engine)
    LaunchedEffect(engine, scene) {
        launch { snapshotFlow { scene.window }.collect(engine::fit) }
        launch { snapshotFlow { scene.locator.move }.collect(engine::go) }
        launch { snapshotFlow { scene.sight }.filterNotNull().collect(scene::follow) }
        launch { snapshotFlow { engine.settles }.filterNotNull().collectLatest(scene::settle) }
    }
}

@Composable
private fun DressMap(engine: MapEngine) {
    val assets = LocalContext.current.assets
    val isDark = isDarkMode()
    val isJapanese = isJapanese()
    LaunchedEffect(engine, isDark, isJapanese) {
        val style =
            withContext(Dispatchers.IO) {
                val template = assets.open(MapStyle.ASSET).bufferedReader().use { it.readText() }
                MapStyle.json(template, isDark, isJapanese)
            }
        engine.dress(style)
    }
}

@Composable
private fun rememberMapView(engine: MapEngine): MapView {
    val context = LocalContext.current
    val lifecycle = LocalLifecycleOwner.current.lifecycle
    val view = remember(context, engine) { mapView(context).apply { getMapAsync(engine::open) } }
    DisposableEffect(lifecycle, view) {
        val steps = MapViewSteps(view)
        lifecycle.addObserver(steps)
        onDispose {
            lifecycle.removeObserver(steps)
            steps.end()
        }
    }
    return view
}

private fun mapView(context: Context): MapView {
    MapLibre.getInstance(context)
    val options = MapLibreMapOptions.createFromAttributes(context).textureMode(true)
    return MapView(context, options).apply { onCreate(null) }
}

private class MapViewSteps(
    private val view: MapView,
) : LifecycleEventObserver {
    private var reached = Lifecycle.State.CREATED

    override fun onStateChanged(
        source: LifecycleOwner,
        event: Lifecycle.Event,
    ) {
        reached = event.targetState
        when (event) {
            Lifecycle.Event.ON_START -> view.onStart()
            Lifecycle.Event.ON_RESUME -> view.onResume()
            Lifecycle.Event.ON_PAUSE -> view.onPause()
            Lifecycle.Event.ON_STOP -> view.onStop()
            else -> Unit
        }
    }

    fun end() {
        if (reached == Lifecycle.State.RESUMED) view.onPause()
        if (reached.isAtLeast(Lifecycle.State.STARTED)) view.onStop()
        view.onDestroy()
    }
}
