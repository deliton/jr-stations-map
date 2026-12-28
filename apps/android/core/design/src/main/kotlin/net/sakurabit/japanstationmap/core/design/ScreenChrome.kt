package net.sakurabit.japanstationmap.core.design

import android.app.Activity
import android.content.Context
import android.content.ContextWrapper
import android.view.Window
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.asPaddingValues
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.tappableElement
import androidx.compose.foundation.layout.windowInsetsBottomHeight
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.isTraversalGroup
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.traversalIndex
import androidx.compose.ui.unit.Dp
import androidx.core.view.WindowCompat
import java.util.WeakHashMap

val LocalScreenIsFront = compositionLocalOf { true }

@Composable
fun topInset(): Dp = WindowInsets.safeDrawing.asPaddingValues().calculateTopPadding()

@Composable
fun ButtonBarGround(color: Color, modifier: Modifier = Modifier) {
    Box(
        modifier
            .fillMaxWidth()
            .windowInsetsBottomHeight(WindowInsets.tappableElement)
            .background(color)
    )
}

@Composable
fun ScreenChrome(
    onBack: () -> Unit,
    modifier: Modifier = Modifier,
    kind: JRIconButtonKind = JRIconButtonKind.floating,
    isDark: Boolean = false,
    content: @Composable BoxScope.() -> Unit
) {
    Box(modifier.semantics { isTraversalGroup = true }) {
        content()
        ButtonBarGround(JRColor.BgPage.color, Modifier.align(Alignment.BottomCenter))
        JRIconButton(
            icon = JRIcons.Back,
            label = stringResource(R.string.design_back),
            kind = if (isDark) JRIconButtonKind.dark else kind,
            onClick = onBack,
            modifier =
                Modifier
                    .align(Alignment.TopStart)
                    .padding(top = topInset())
                    .padding(horizontal = Space.pt16)
                    .testTag("screen.back")
                    .semantics { traversalIndex = -1f }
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
        LightClocks.hold(activity.window)
        bars.isAppearanceLightStatusBars = false
        onDispose { bars.isAppearanceLightStatusBars = LightClocks.release(activity.window) && !isDark }
    }
}

private object LightClocks {
    private val holders = WeakHashMap<Window, Int>()

    fun hold(window: Window) {
        holders[window] = (holders[window] ?: 0) + 1
    }

    fun release(window: Window): Boolean {
        val left = (holders[window] ?: 1) - 1
        holders[window] = left
        return left == 0
    }
}

private tailrec fun Context.activity(): Activity? = when (this) {
    is Activity -> this
    is ContextWrapper -> baseContext.activity()
    else -> null
}
