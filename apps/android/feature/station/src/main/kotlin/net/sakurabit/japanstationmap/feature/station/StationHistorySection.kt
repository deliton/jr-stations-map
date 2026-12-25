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
import net.sakurabit.japanstationmap.core.design.GlossaryList
import net.sakurabit.japanstationmap.core.design.HistoryTimeline
import net.sakurabit.japanstationmap.core.design.JRIcon
import net.sakurabit.japanstationmap.core.design.JRIcons
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.JRTheme
import net.sakurabit.japanstationmap.core.design.LocalIsJapanese
import net.sakurabit.japanstationmap.core.design.LocalReduceMotion
import net.sakurabit.japanstationmap.core.design.Motion
import net.sakurabit.japanstationmap.core.design.Radius
import net.sakurabit.japanstationmap.core.design.Size
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.plainClickable

private const val CLOSED_DEGREES = 90f

@Composable
fun StationHistoryHeader(header: HistoryHeader, topInset: Dp) {
    val isJapanese = LocalIsJapanese.current
    val intro = header.intro.resolved(isJapanese)
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .testTag("history.header")
            .background(JRTheme.colors.inkSurface)
            .padding(horizontal = Space.pt20)
            .padding(top = topInset + Size.hit + Space.pt16, bottom = Space.pt24),
        verticalArrangement = Arrangement.spacedBy(Space.pt6),
    ) {
        JRText(
            text = header.kicker.resolved(isJapanese).uppercase(),
            style = JRTextStyle.eyebrow,
            color = JRTheme.colors.historyOnDark,
        )
        JRText(
            text = header.title.resolved(isJapanese),
            style = JRTextStyle.titleStory,
            color = JRTheme.colors.onDark,
            modifier = Modifier.testTag("history.title").semantics { heading() },
        )
        if (intro.isNotEmpty()) {
            JRText(
                text = intro,
                style = JRTextStyle.bodyIntro,
                color = JRTheme.colors.onDarkSecondary,
                modifier = Modifier.testTag("history.intro"),
            )
        }
    }
}

@Composable
fun StationHistorySection(page: HistoryPage, isAnimated: Boolean, onNearby: (() -> Unit)?) {
    Column(Modifier.testTag("history"), verticalArrangement = Arrangement.spacedBy(Space.pt28)) {
        if (page.hasTimeline) {
            Column(verticalArrangement = Arrangement.spacedBy(Space.pt14)) {
                SectionHeading(stringResource(R.string.history_timeline), Modifier.padding(horizontal = Space.pt4))
                HistoryTimeline(
                    moments = page.timeline(LocalIsJapanese.current),
                    isAnimated = isAnimated,
                    onNearby = onNearby,
                    modifier = Modifier.testTag("history.timeline"),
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
        SectionHeading(stringResource(R.string.history_curiosities), Modifier.padding(horizontal = Space.pt4))
        curiosities.forEach { CuriosityCard(it) }
    }
}

@Composable
fun CuriosityCard(curiosity: Curiosity, startsOpen: Boolean = false) {
    var isOpen by rememberSaveable(curiosity.id) { mutableStateOf(startsOpen) }
    val reduceMotion = LocalReduceMotion.current
    val title = curiosity.title
    Column(Modifier.fillMaxWidth().background(JRTheme.colors.surface, ContinuousShape(Radius.pt16))) {
        if (title != null) {
            CuriosityTitle(
                title = title.resolved(LocalIsJapanese.current),
                isOpen = isOpen,
                modifier = Modifier
                    .testTag("history.curiosity.${curiosity.id}")
                    .plainClickable({ isOpen = !isOpen }),
            )
        }
        AnimatedVisibility(
            visible = isOpen || title == null,
            enter = fadeIn(Motion.snappy(reduceMotion)) + expandVertically(Motion.snappy(reduceMotion), clip = false),
            exit = fadeOut(Motion.snappy(reduceMotion)) + shrinkVertically(Motion.snappy(reduceMotion), clip = false),
        ) {
            CuriosityBody(curiosity)
        }
    }
}

@Composable
private fun CuriosityTitle(title: String, isOpen: Boolean, modifier: Modifier) {
    val turn by animateFloatAsState(
        targetValue = if (isOpen) -CLOSED_DEGREES else CLOSED_DEGREES,
        animationSpec = Motion.snappy(LocalReduceMotion.current),
    )
    val value = stringResource(if (isOpen) R.string.station_expanded else R.string.station_collapsed)
    Row(
        modifier = modifier
            .semantics { stateDescription = value }
            .fillMaxWidth()
            .heightIn(min = 56.dp)
            .padding(horizontal = Space.pt16, vertical = Space.pt12),
        horizontalArrangement = Arrangement.spacedBy(Space.pt12),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        JRText(text = title, style = JRTextStyle.term, color = JRTheme.colors.ink, modifier = Modifier.weight(1f))
        JRIcon(JRIcons.ChevronRight, Size.icon, JRTheme.colors.textLabel, Modifier.rotate(turn))
    }
}

@Composable
private fun CuriosityBody(curiosity: Curiosity) {
    JRText(
        text = curiosity.text.resolved(LocalIsJapanese.current),
        style = JRTextStyle.bodyCompact,
        color = JRTheme.colors.textBody,
        modifier = Modifier
            .testTag("history.curiosity.${curiosity.id}.text")
            .padding(horizontal = Space.pt16)
            .padding(top = if (curiosity.title == null) Space.pt16 else 0.dp, bottom = Space.pt16),
    )
}
