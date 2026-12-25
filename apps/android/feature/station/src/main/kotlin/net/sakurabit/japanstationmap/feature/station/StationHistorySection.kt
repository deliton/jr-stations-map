package net.sakurabit.japanstationmap.feature.station

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.design.ContinuousShape
import net.sakurabit.japanstationmap.core.design.Eyebrow
import net.sakurabit.japanstationmap.core.design.GlossaryList
import net.sakurabit.japanstationmap.core.design.HistoryTimeline
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRIcon
import net.sakurabit.japanstationmap.core.design.JRIcons
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.Motion
import net.sakurabit.japanstationmap.core.design.PlainButton
import net.sakurabit.japanstationmap.core.design.Radius
import net.sakurabit.japanstationmap.core.design.SectionTitle
import net.sakurabit.japanstationmap.core.design.Size
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.isJapanese
import net.sakurabit.japanstationmap.core.design.reduceMotion
import net.sakurabit.japanstationmap.core.design.resolved

private const val CLOSED_DEGREES = 90f

@Composable
internal fun StationHistoryHeader(header: HistoryHeader, topInset: Dp) {
    val intro = header.intro.resolved()
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .testTag("history.header")
            .background(JRColor.InkSurface.color)
            .padding(horizontal = Space.pt20)
            .padding(top = topInset + Size.hit + Space.pt16, bottom = Space.pt24),
        verticalArrangement = Arrangement.spacedBy(Space.pt6)
    ) {
        Eyebrow(header.kicker.resolved(), JRColor.HistoryOnDark.color)
        JRText(
            text = header.title.resolved(),
            style = JRTextStyle.TitleStory,
            color = JRColor.OnDark.color,
            modifier = Modifier.testTag("history.title").semantics { heading() }
        )
        if (intro.isNotEmpty()) {
            JRText(
                text = intro,
                style = JRTextStyle.BodyIntro,
                color = JRColor.OnDarkSecondary.color,
                modifier = Modifier.testTag("history.intro")
            )
        }
    }
}

@Composable
internal fun StationHistorySection(page: HistoryPage, isAnimated: Boolean, onNearby: (() -> Unit)?) {
    Column(Modifier.testTag("history"), verticalArrangement = Arrangement.spacedBy(Space.pt28)) {
        if (page.hasTimeline) {
            Column(verticalArrangement = Arrangement.spacedBy(Space.pt14)) {
                SectionTitle(stringResource(R.string.history_timeline), Modifier.padding(horizontal = Space.pt4))
                HistoryTimeline(
                    moments = page.timeline(isJapanese()),
                    isAnimated = isAnimated,
                    onNearby = onNearby,
                    modifier = Modifier.testTag("history.timeline")
                )
            }
        }
        if (page.glossary.isNotEmpty()) {
            GlossaryList(page.glossary, Modifier.testTag("history.glossary"))
        }
        if (page.curiosities.isNotEmpty()) {
            CuriosityList(page.curiosities)
        }
    }
}

@Composable
private fun CuriosityList(curiosities: List<Curiosity>) {
    Column(Modifier.testTag("history.curiosities"), verticalArrangement = Arrangement.spacedBy(Space.pt14)) {
        SectionTitle(stringResource(R.string.history_curiosities), Modifier.padding(horizontal = Space.pt4))
        curiosities.forEach { CuriosityCard(it) }
    }
}

@Composable
internal fun CuriosityCard(curiosity: Curiosity, startsOpen: Boolean = false) {
    var isOpen by rememberSaveable(curiosity.id) { mutableStateOf(startsOpen) }
    val reduceMotion = reduceMotion()
    val title = curiosity.title
    Column(Modifier.fillMaxWidth().background(JRColor.Surface.color, ContinuousShape(Radius.pt16))) {
        if (title != null) {
            CuriosityTitle(
                title = title.resolved(),
                isOpen = isOpen,
                onToggle = { isOpen = !isOpen },
                modifier = Modifier.testTag("history.curiosity.${curiosity.id}")
            )
        }
        AnimatedVisibility(
            visible = isOpen || title == null,
            enter =
                fadeIn(Motion.respecting(reduceMotion, Motion.snappy())) +
                    expandVertically(Motion.respecting(reduceMotion, Motion.snappy()), clip = false),
            exit =
                fadeOut(Motion.respecting(reduceMotion, Motion.snappy())) +
                    shrinkVertically(Motion.respecting(reduceMotion, Motion.snappy()), clip = false)
        ) {
            CuriosityBody(curiosity)
        }
    }
}

@Composable
private fun CuriosityTitle(title: String, isOpen: Boolean, onToggle: () -> Unit, modifier: Modifier = Modifier) {
    val turn by animateFloatAsState(
        targetValue = if (isOpen) -CLOSED_DEGREES else CLOSED_DEGREES,
        animationSpec = Motion.respecting(reduceMotion(), Motion.snappy()),
        label = "turn"
    )
    val value = stringResource(if (isOpen) R.string.station_expanded else R.string.station_collapsed)
    PlainButton(onToggle, modifier.fillMaxWidth().semantics { stateDescription = value }) {
        Row(
            modifier = Modifier.heightIn(min = 56.dp).padding(horizontal = Space.pt16, vertical = Space.pt12),
            horizontalArrangement = Arrangement.spacedBy(Space.pt12),
            verticalAlignment = Alignment.CenterVertically
        ) {
            JRText(title, JRTextStyle.Term, JRColor.Ink.color, Modifier.weight(1f))
            JRIcon(JRIcons.ChevronRight, Size.icon, JRColor.TextLabel.color, Modifier.rotate(turn))
        }
    }
}

@Composable
private fun CuriosityBody(curiosity: Curiosity) {
    JRText(
        text = curiosity.text.resolved(),
        style = JRTextStyle.BodyCompact,
        color = JRColor.TextBody.color,
        modifier = Modifier
            .testTag("history.curiosity.${curiosity.id}.text")
            .padding(horizontal = Space.pt16)
            .padding(top = if (curiosity.title == null) Space.pt16 else 0.dp, bottom = Space.pt16)
    )
}
