package net.sakurabit.japanstationmap.feature.map

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.asPaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableDoubleStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch
import net.sakurabit.japanstationmap.core.data.PlaneSize
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.topInset

@Composable
fun MapHomeView(
    scene: MapScene,
    onOpen: (MapRoute) -> Unit,
    modifier: Modifier = Modifier,
    isCovered: Boolean = false,
    topBar: @Composable () -> Unit = {}
) {
    val density = LocalDensity.current.density
    val scope = rememberCoroutineScope()
    val engine = remember(scene, density) { MapEngine(scene, density.toDouble()) }
    val reach: (MapTarget) -> Unit = { target -> scope.launch { scene.reach(target) } }
    var top by remember { mutableDoubleStateOf(0.0) }
    var bottom by remember { mutableDoubleStateOf(0.0) }
    MapHomeEffects(scene, isCovered)
    BoxWithConstraints(modifier.fillMaxSize()) {
        val size = PlaneSize(maxWidth.value.toDouble(), maxHeight.value.toDouble())
        val under = WindowInsets.navigationBars.asPaddingValues().calculateBottomPadding()
        SideEffect { scene.window = MapWindow(size, top = top, bottom = bottom) }
        MapGround(scene, engine, reach)
        Box(Modifier.padding(top = top.dp).fillMaxSize()) {
            MapCalloutLayer(scene.places, top, onOpen = { onOpen(MapRoute.Place(it)) })
        }
        MapHead(scene, engine, onHeight = { top = it / density.toDouble() }, topBar)
        MapFoot(onHeight = { bottom = it / density.toDouble() }, Modifier.align(Alignment.BottomCenter))
        MapPanel(
            scene = scene,
            room = SheetRoom(maxHeight - under, under, isCovered),
            onOpen = onOpen,
            onLocate = { scope.launch { scene.locate() } },
            modifier = Modifier.align(Alignment.BottomCenter).padding(bottom = under)
        )
    }
    LocationAlert(scene.locator.notice) { scene.locator.notice = null }
}

@Composable
private fun MapGround(scene: MapScene, engine: MapEngine, reach: (MapTarget) -> Unit) {
    val context = LocalContext.current
    if (remember(context) { MapSupport.isThere(context) }) {
        MapCanvas(scene, engine, { spot -> MapTouch.target(scene, spot)?.let(reach) }, Modifier.fillMaxSize())
        MapPaint(scene, engine.painter)
        MapOverlay(scene, reach)
    } else {
        NoMap(scene, Modifier.fillMaxSize())
    }
}

suspend fun MapScene.reach(target: MapTarget) {
    when (target) {
        is MapTarget.Station -> picker.select(target.id)
        is MapTarget.Place -> picker.togglePlace(target.id, ::project)
    }
}

suspend fun MapScene.locate() {
    val location = location ?: return
    locator.locate(location, store, picker)
}

@Composable
private fun MapHomeEffects(scene: MapScene, isCovered: Boolean) {
    val location = scene.location
    DisposableEffect(location, isCovered) {
        if (!isCovered) location?.start()
        onDispose { location?.stop() }
    }
    LaunchedEffect(scene) {
        launch {
            snapshotFlow { location?.fix }.collectLatest { scene.locator.update(it, scene.store, scene.picker) }
        }
        launch {
            var seen = location?.failures
            snapshotFlow { location?.failures }.collect {
                if (it != seen) scene.locator.fail()
                seen = it
            }
        }
        launch { snapshotFlow { scene.marks.covers }.collect(scene.motion::cover) }
        launch {
            snapshotFlow { listOf(scene.window, scene.layers, scene.picker.marked, location?.fix) }
                .collect { scene.arrange() }
        }
    }
}

@Composable
private fun MapHead(scene: MapScene, engine: MapEngine, onHeight: (Int) -> Unit, topBar: @Composable () -> Unit) {
    val picker = scene.picker
    val area = picker.selection?.fact?.let { AreaChipState(it.town, picker.showsArea) }
    Column(Modifier.fillMaxWidth()) {
        Column(
            Modifier
                .onSizeChanged { onHeight(it.height) }
                .padding(top = topInset())
        ) {
            topBar()
            MapControls(scene.layers, scene::show, area, picker::toggleArea)
        }
        Box(Modifier.fillMaxWidth().padding(top = Space.pt8)) {
            MapScaleBar(scene.ruler, Modifier.align(Alignment.CenterStart).padding(start = Space.pt16))
            MapCompass(
                heading = scene.sight?.heading ?: 0.0,
                onClick = engine::faceNorth,
                modifier = Modifier.align(Alignment.TopEnd).padding(end = Space.pt16)
            )
            MapStatusLabel(scene.map.status, Modifier.align(Alignment.TopCenter))
        }
    }
}

@Composable
private fun MapFoot(onHeight: (Int) -> Unit, modifier: Modifier = Modifier) {
    val under = WindowInsets.navigationBars.asPaddingValues().calculateBottomPadding()
    Column(modifier.fillMaxWidth()) {
        Row { MapCredit() }
        StationSheetReserve(Modifier.onSizeChanged { onHeight(it.height) }.padding(bottom = under))
    }
}
