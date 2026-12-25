package net.sakurabit.japanstationmap

import androidx.compose.animation.core.Animatable
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.semantics
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.Motion
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.TextFit
import net.sakurabit.japanstationmap.core.design.reduceMotion
import net.sakurabit.japanstationmap.core.design.rememberReveal
import net.sakurabit.japanstationmap.core.design.reveal
import net.sakurabit.japanstationmap.feature.places.SplashMark

@Composable
fun SplashScreen(modifier: Modifier = Modifier, isAnimated: Boolean = true) {
    val draws = isAnimated && !reduceMotion()
    val progress = remember { Animatable(if (draws) 0f else 1f) }
    LaunchedEffect(progress) { progress.animateTo(1f, Motion.draw()) }
    Column(
        modifier = modifier
            .fillMaxSize()
            .background(JRColor.InkSurface.color)
            .safeDrawingPadding()
            .testTag("splash")
            .semantics(mergeDescendants = true) {},
        verticalArrangement = Arrangement.spacedBy(Space.pt24, Alignment.CenterVertically),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        SplashMark(progress::value)
        SplashTexts(Modifier.reveal(rememberReveal(order = 4, isAnimated = isAnimated)))
    }
}

@Composable
private fun SplashTexts(modifier: Modifier = Modifier) {
    Column(
        modifier = modifier,
        verticalArrangement = Arrangement.spacedBy(Space.pt6),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        JRText(
            text = stringResource(R.string.splash_title),
            style = JRTextStyle.TitlePage,
            color = JRColor.OnDark.color,
            fit = TextFit.centered
        )
        JRText(
            text = stringResource(R.string.splash_tagline),
            style = JRTextStyle.Subtitle,
            color = JRColor.OnDarkSecondary.color,
            fit = TextFit.centered
        )
    }
}
