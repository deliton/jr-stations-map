package net.sakurabit.japanstationmap.feature.map

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.asPaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRIcons
import net.sakurabit.japanstationmap.core.design.StatusMessage
import net.sakurabit.japanstationmap.core.design.StatusText
import net.sakurabit.japanstationmap.core.design.topInset

@Composable
fun NoMapHome(scene: MapScene, actions: HomeActions, modifier: Modifier = Modifier, isCovered: Boolean = false) {
    MapHomeEffects(scene, isCovered)
    LaunchedEffect(scene) { scene.picker.start(StationMapDefaults.start.center) }
    BoxWithConstraints(modifier.fillMaxSize().background(JRColor.BgPage.color)) {
        val under = WindowInsets.navigationBars.asPaddingValues().calculateBottomPadding()
        Column(Modifier.padding(top = topInset())) {
            HomeBar(actions)
            Box(Modifier.weight(1f).fillMaxWidth(), contentAlignment = Alignment.Center) { NoMapMessage() }
            StationSheetReserve(Modifier.padding(bottom = under))
        }
        MapPanel(
            scene = scene,
            room = SheetRoom(maxHeight - under, under, isCovered),
            onOpen = actions.onOpen,
            onLocate = null,
            modifier = Modifier.align(Alignment.BottomCenter).padding(bottom = under)
        )
    }
}

@Composable
private fun NoMapMessage() = StatusMessage(
    StatusText(
        icon = JRIcons.Map,
        title = stringResource(R.string.map_not_supported),
        message = stringResource(R.string.map_not_supported_message)
    )
)
