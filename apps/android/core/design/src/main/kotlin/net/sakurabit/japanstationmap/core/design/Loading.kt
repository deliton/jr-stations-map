package net.sakurabit.japanstationmap.core.design

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.ContentTransform
import androidx.compose.animation.SizeTransform
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.wrapContentHeight
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import net.sakurabit.japanstationmap.core.data.Loadable

data class StatusText(val icon: JRIcons, val title: String, val message: String)

@Composable
fun StatusMessage(text: StatusText, modifier: Modifier = Modifier, onRetry: (() -> Unit)? = null) {
    Column(
        modifier = modifier.fillMaxWidth().testTag("status.message").padding(Space.pt24),
        verticalArrangement = Arrangement.spacedBy(Space.pt12),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        IconTile(
            look =
                IconTileLook(text.icon, Size.iconLG, JRColor.TextSecondary.color, JRColor.SurfaceSunken.color),
            size = Size.tileLarge,
            shape = CircleShape
        )
        SectionTitle(text.title)
        JRText(text.message, JRTextStyle.Body, JRColor.TextSecondary.color, fit = TextFit.centered)
        if (onRetry != null) {
            JRButton(
                title = stringResource(R.string.design_retry),
                onClick = onRetry,
                modifier = Modifier.testTag("status.retry"),
                kind = JRButtonKind.small
            )
        }
    }
}

object StatusTexts {
    @Composable
    fun failed(): StatusText = closed(stringResource(R.string.design_load_failed_retry))

    @Composable
    fun unreadable(): StatusText = closed(stringResource(R.string.design_load_failed))

    @Composable
    fun missing(): StatusText = StatusText(
        icon = JRIcons.Search,
        title = stringResource(R.string.design_missing_title),
        message = stringResource(R.string.design_missing)
    )

    @Composable
    private fun closed(message: String): StatusText =
        StatusText(JRIcons.Close, stringResource(R.string.design_load_failed_title), message)
}

@Composable
fun <T : Any> rememberLoaded(load: suspend () -> T?): Loadable<T> {
    var state by remember { mutableStateOf<Loadable<T>>(Loadable.Loading) }
    LaunchedEffect(Unit) { state = Loadable.from(load) }
    return state
}

@Composable
fun <T : Any> LoadingView(
    state: Loadable<T>,
    placeholder: @Composable () -> Unit,
    modifier: Modifier = Modifier,
    isAnimated: Boolean = true,
    content: @Composable (T) -> Unit
) {
    AnimatedContent(
        targetState = state,
        modifier = modifier,
        transitionSpec = { loadingTransition(targetState) },
        contentAlignment = Alignment.Center,
        label = "loading"
    ) { shown ->
        when (shown) {
            is Loadable.Loading -> Shimmering(isAnimated = isAnimated, content = placeholder)
            is Loadable.Loaded -> content(shown.value)
            is Loadable.Missing -> StatusMessage(StatusTexts.missing(), Modifier.wrapContentHeight())
            is Loadable.Failed -> StatusMessage(StatusTexts.unreadable(), Modifier.wrapContentHeight())
        }
    }
}

private fun <T : Any> loadingTransition(target: Loadable<T>): ContentTransform {
    val settle = Transitions.settle()
    val isStatus = target is Loadable.Missing || target is Loadable.Failed
    val enter = if (isStatus) settle.enter else fadeIn(Motion.fade())
    return ContentTransform(enter, fadeOut(Motion.fade()), sizeTransform = null as SizeTransform?)
}
