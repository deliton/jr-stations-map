package net.sakurabit.japanstationmap.feature.places

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.scale
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size as Area
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.hideFromAccessibility
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.design.ButtonBarGround
import net.sakurabit.japanstationmap.core.design.JRButton
import net.sakurabit.japanstationmap.core.design.JRButtonKind
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.UserLocationMarker
import net.sakurabit.japanstationmap.core.design.isAccessibilitySize
import net.sakurabit.japanstationmap.core.design.rememberReveal
import net.sakurabit.japanstationmap.core.design.reveal
import net.sakurabit.japanstationmap.core.design.topInset

private const val COLUMNS = 15
private const val ROWS = 14
private const val EYEBROW = "駅を探そう"
private const val MARK_SCALE = 1.6f

@Composable
fun LocationPermissionScreen(onContinue: () -> Unit, modifier: Modifier = Modifier, isAnimated: Boolean = true) {
    Column(modifier.fillMaxSize().background(JRColor.InkSurface.color)) {
        if (isAccessibilitySize()) {
            Box(Modifier.fillMaxSize()) {
                Column(Modifier.fillMaxSize().padding(top = topInset()).verticalScroll(rememberScrollState())) {
                    PermissionPanel(onContinue, isAnimated, Modifier.padding(top = Space.pt24))
                }
                ButtonBarGround(JRColor.InkSurface.color, Modifier.align(Alignment.BottomCenter))
            }
        } else {
            OnboardingMap(isAnimated, Modifier.fillMaxWidth().weight(1f))
            PermissionPanel(onContinue, isAnimated)
        }
    }
}

@Composable
private fun OnboardingMap(isAnimated: Boolean, modifier: Modifier = Modifier) {
    val block = JRColor.MapBlock.color
    val ink = JRColor.InkSurface.color
    val fade = Brush.verticalGradient(0f to ink.copy(alpha = 0f), 0.5f to ink.copy(alpha = 0f), 1f to ink)
    Box(
        modifier = modifier
            .clipToBounds()
            .background(JRColor.MapBg.color)
            .drawBehind { blocks(block) }
            .clearAndSetSemantics {},
        contentAlignment = Alignment.Center
    ) {
        SplashMark({ 1f }, Modifier.scale(MARK_SCALE))
        UserLocationMarker(Modifier.offset(46.dp, 64.dp), isAnimated = isAnimated)
        Box(Modifier.matchParentSize().background(fade))
    }
}

private fun DrawScope.blocks(color: Color) {
    val gap = 6.dp.toPx()
    val across = (size.width - gap * (COLUMNS - 1)) / COLUMNS
    val down = (size.height - gap * (ROWS - 1)) / ROWS
    val side = minOf(across, down)
    val left = (size.width - side * COLUMNS - gap * (COLUMNS - 1)) / 2
    val top = (size.height - side * ROWS - gap * (ROWS - 1)) / 2
    val corner = CornerRadius(2.dp.toPx())
    repeat(ROWS * COLUMNS) { index ->
        val place = Offset(left + (index % COLUMNS) * (side + gap), top + (index / COLUMNS) * (side + gap))
        drawRoundRect(color, place, Area(side, side), corner)
    }
}

@Composable
private fun PermissionPanel(onContinue: () -> Unit, isAnimated: Boolean, modifier: Modifier = Modifier) {
    val texts = rememberReveal(order = 1, isAnimated = isAnimated)
    val button = rememberReveal(order = 2, isAnimated = isAnimated)
    Column(
        modifier = modifier
            .navigationBarsPadding()
            .padding(start = Space.pt24, end = Space.pt24, bottom = Space.pt40),
        verticalArrangement = Arrangement.spacedBy(Space.pt20)
    ) {
        PermissionTexts(Modifier.reveal(texts))
        JRButton(
            title = stringResource(R.string.onboarding_continue),
            onClick = onContinue,
            modifier = Modifier.testTag("onboarding.continue").reveal(button),
            kind = JRButtonKind.ctaLight
        )
    }
}

@Composable
private fun PermissionTexts(modifier: Modifier = Modifier) {
    Column(modifier, verticalArrangement = Arrangement.spacedBy(Space.pt10)) {
        JRText(
            text = EYEBROW,
            style = JRTextStyle.JpEyebrow,
            color = JRColor.HistoryOnDark.color,
            modifier = Modifier.semantics { hideFromAccessibility() }
        )
        JRText(
            text = stringResource(R.string.onboarding_title),
            style = JRTextStyle.TitleStory,
            color = JRColor.OnDark.color,
            modifier = Modifier.semantics { heading() }
        )
        JRText(stringResource(R.string.onboarding_body), JRTextStyle.BodyIntro, JRColor.OnDarkSecondary.color)
    }
}
