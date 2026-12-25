package net.sakurabit.japanstationmap.core.design

import android.content.res.Configuration
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalResources
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import java.util.Locale

enum class PreviewGround(val color: JRColor) {
    Page(JRColor.BgPage),
    Surface(JRColor.Surface),
    Map(JRColor.MapBg),
    Ink(JRColor.InkSurface)
}

class JRPreview(val name: String, val content: @Composable () -> Unit) {
    val fileName: String get() = name.replace(Regex("[^A-Za-z0-9]+"), "-") + ".1.png"

    companion object {
        fun matching(previews: List<JRPreview>, query: String): List<JRPreview> =
            previews.filter { it.name.contains(query.trim(), ignoreCase = true) }
    }
}

@Composable
fun PreviewPair(
    modifier: Modifier = Modifier,
    ground: PreviewGround = PreviewGround.Page,
    inset: Dp = Space.pt16,
    width: Dp = 375.dp,
    content: @Composable () -> Unit
) {
    Column(modifier.width(width)) {
        for (isDark in listOf(false, true)) {
            CompositionLocalProvider(LocalDarkMode provides isDark, LocalHoldsMotion provides true) {
                Box(Modifier.fillMaxWidth().background(ground.color.color).padding(inset)) { content() }
            }
        }
    }
}

@Composable
fun Japanese(content: @Composable () -> Unit) {
    val base = LocalConfiguration.current
    val configuration = remember(base) { Configuration(base).apply { setLocale(Locale.JAPAN) } }
    val context = LocalContext.current
    val resources = remember(context, configuration) { context.createConfigurationContext(configuration).resources }
    CompositionLocalProvider(
        LocalConfiguration provides configuration,
        LocalResources provides resources,
        content = content
    )
}

@Composable
fun LargeTextFrame(
    modifier: Modifier = Modifier,
    fontScale: Float = JRTextScale.ACCESSIBILITY_3,
    content: @Composable () -> Unit
) {
    CompositionLocalProvider(LocalFontScale provides fontScale, LocalHoldsMotion provides true) {
        Box(modifier.width(375.dp).background(JRColor.BgPage.color).padding(Space.pt16)) { content() }
    }
}
