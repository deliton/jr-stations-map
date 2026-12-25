package net.sakurabit.japanstationmap.core.design

import android.app.Activity
import android.content.Context
import android.content.ContextWrapper
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.isTraversalGroup
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.traversalIndex
import androidx.core.view.WindowCompat

val LocalScreenIsFront = compositionLocalOf { true }

@Composable
fun ScreenChrome(
    onBack: () -> Unit,
    modifier: Modifier = Modifier,
    kind: JRIconButtonKind = JRIconButtonKind.floating,
    isDark: Boolean = false,
    content: @Composable BoxScope.() -> Unit,
) {
    Box(modifier.semantics { isTraversalGroup = true }) {
        content()
        JRIconButton(
            icon = JRIcons.Back,
            label = stringResource(R.string.design_back),
            kind = if (isDark) JRIconButtonKind.dark else kind,
            onClick = onBack,
            modifier =
                Modifier
                    .align(Alignment.TopStart)
                    .statusBarsPadding()
                    .padding(horizontal = Space.pt16)
                    .testTag("screen.back")
                    .semantics { traversalIndex = -1f },
        )
    }
    if (isDark && LocalScreenIsFront.current) LightStatusBar()
}

@Composable
fun LightStatusBar() {
    val activity = LocalContext.current.activity() ?: return
    val view = LocalView.current
    val isDark = isDarkMode()
    DisposableEffect(activity, view, isDark) {
        val bars = WindowCompat.getInsetsController(activity.window, view)
        bars.isAppearanceLightStatusBars = false
        onDispose { bars.isAppearanceLightStatusBars = !isDark }
    }
}

private tailrec fun Context.activity(): Activity? =
    when (this) {
        is Activity -> this
        is ContextWrapper -> baseContext.activity()
        else -> null
    }
