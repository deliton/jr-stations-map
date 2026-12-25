package net.sakurabit.japanstationmap.feature.map

import android.content.Context
import android.content.pm.PackageManager
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.stringResource
import net.sakurabit.japanstationmap.core.design.JRIcons
import net.sakurabit.japanstationmap.core.design.StatusMessage
import net.sakurabit.japanstationmap.core.design.StatusText
import net.sakurabit.japanstationmap.core.design.isDarkMode

object MapSupport {
    fun isThere(context: Context): Boolean =
        context.packageManager.hasSystemFeature(PackageManager.FEATURE_VULKAN_HARDWARE_VERSION)
}

@Composable
fun NoMap(scene: MapScene, modifier: Modifier = Modifier) {
    LaunchedEffect(scene) { scene.picker.start(StationMapDefaults.start.center) }
    Box(modifier.background(Color(MapPalette.land(isDarkMode()))), contentAlignment = Alignment.Center) {
        StatusMessage(
            StatusText(
                icon = JRIcons.Map,
                title = stringResource(R.string.map_not_supported),
                message = stringResource(R.string.map_not_supported_message)
            )
        )
    }
}
