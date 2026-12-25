package net.sakurabit.japanstationmap.core.location

import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.lifecycle.compose.LifecycleResumeEffect

@Composable
fun LocationPermission(source: PlatformLocationSource) {
    val launcher =
        rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions(), source::answer)
    DisposableEffect(source, launcher) {
        source.asker = launcher::launch
        onDispose { source.asker = null }
    }
    LifecycleResumeEffect(source) {
        source.refresh()
        onPauseOrDispose {}
    }
}
