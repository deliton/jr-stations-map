package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.YearSpan
import kotlin.math.roundToInt

data class TimelineEvent(
    val years: YearSpan,
    val text: LocalizedText,
)

sealed interface PresentMoment {
    val text: LocalizedText

    data class Today(
        override val text: LocalizedText,
    ) : PresentMoment

    data class Latest(
        val event: TimelineEvent,
    ) : PresentMoment {
        override val text: LocalizedText get() = event.text
    }
}

val PresentMoment.isNow: Boolean get() = this is PresentMoment.Today

data class HistoryMoments(
    val past: List<TimelineEvent>,
    val present: PresentMoment? = null,
    val upcoming: List<TimelineEvent> = emptyList(),
)

object TimelineEra {
    val dots =
        listOf(
            JRColor.Timeline1,
            JRColor.Timeline2,
            JRColor.Timeline3,
            JRColor.Timeline4,
            JRColor.Timeline5,
            JRColor.Timeline6,
            JRColor.Timeline7,
            JRColor.Timeline8,
        )

    val years =
        listOf(
            JRColor.TimelineYear1,
            JRColor.TimelineYear2,
            JRColor.TimelineYear3,
            JRColor.TimelineYear4,
            JRColor.TimelineYear5,
            JRColor.TimelineYear6,
            JRColor.TimelineYear7,
            JRColor.TimelineYear8,
        )

    fun index(
        position: Int,
        count: Int,
    ): Int = if (count > 1) (position.toDouble() / (count - 1) * dots.lastIndex).roundToInt() else 0
}

@Composable
private fun TimelineDot(
    color: Color,
    modifier: Modifier = Modifier,
) {
    val surface = JRColor.Surface.color
    Box(
        modifier
            .size(18.dp)
            .drawBehind { drawCircle(color.copy(alpha = 0.25f), radius = size.minDimension / 2 + 5.dp.toPx()) }
            .background(color, CircleShape)
            .innerBorder(4.dp, surface, CircleShape),
    )
}

@Composable
private fun TimelineTrack(modifier: Modifier) {
    val shape = ContinuousShape(Radius.pt2)
    val fill =
        Brush.verticalGradient(
            0f to JRColor.Timeline1.color,
            0.3f to JRColor.Timeline3.color,
            0.6f to JRColor.TimelineMid.color,
            1f to JRColor.Timeline8.color,
        )
    Box(modifier) {
        Box(
            Modifier
                .padding(start = 7.dp, top = Space.pt6, bottom = Space.pt40)
                .width(4.dp)
                .fillMaxHeight()
                .jrShadow(JRShadow.timeline, shape)
                .background(fill, shape),
        )
    }
}

@Composable
private fun TimelineEventRow(
    event: TimelineEvent,
    era: Int,
) {
    Row(
        modifier = Modifier.padding(bottom = Space.pt28).semantics(mergeDescendants = true) {},
        horizontalArrangement = Arrangement.spacedBy(Space.pt18),
    ) {
        TimelineDot(TimelineEra.dots[era].color, Modifier.padding(top = Space.pt3))
        Column(verticalArrangement = Arrangement.spacedBy(Space.pt2)) {
            JRText(event.years.text(), JRTextStyle.Year, TimelineEra.years[era].color)
            JRText(event.text.resolved(), JRTextStyle.Body, JRColor.TextBody.color)
        }
    }
}

@Composable
private fun NowMarker(
    isAnimated: Boolean,
    modifier: Modifier = Modifier,
) {
    val fill = Brush.linearGradient(listOf(JRColor.LineKyotoStart.color, JRColor.LineKyotoEnd.color))
    val white = JRColor.OnColored.color
    Box(modifier.size(36.dp), contentAlignment = Alignment.Center) {
        Pulsing(isAnimated) {
            PulseHalo(JRColor.Accent.color, HaloMotion(0.8f, 1.7f, 0.5f), Modifier.size(36.dp))
        }
        Box(
            modifier =
                Modifier
                    .size(32.dp)
                    .jrShadow(JRShadow.now, CircleShape)
                    .background(fill, CircleShape)
                    .ringShadow(JRShadow.now, 3.dp)
                    .innerBorder(3.dp, white, CircleShape),
            contentAlignment = Alignment.Center,
        ) {
            JRIcon(
                icon = JRIcons.ClockRecent,
                size = Size.iconSM,
                color = white,
                modifier = Modifier.castShadow(JRShadow.now, JRIcons.ClockRecent),
            )
        }
    }
}

@Composable
private fun PresentCard(
    moment: PresentMoment,
    onNearby: (() -> Unit)?,
    modifier: Modifier = Modifier,
) {
    Column(
        modifier =
            modifier
                .fillMaxWidth()
                .testTag("history.present")
                .background(JRColor.InkSurface.color, ContinuousShape(Radius.pt16))
                .padding(Space.pt16),
        verticalArrangement = Arrangement.spacedBy(Space.pt10),
    ) {
        PresentCardHeader(moment)
        JRText(moment.text.resolved(), JRTextStyle.Body, JRColor.OnDarkBody.color)
        if (onNearby != null) {
            JRButton(
                title = stringResource(R.string.design_see_whats_nearby),
                onClick = onNearby,
                modifier = Modifier.testTag("history.nearby"),
                kind = JRButtonKind.small,
                icon = JRIcons.Map,
            )
        }
    }
}

@Composable
private fun PresentCardHeader(moment: PresentMoment) {
    val title =
        when (moment) {
            is PresentMoment.Today -> stringResource(R.string.design_today)
            is PresentMoment.Latest -> moment.event.years.text()
        }
    val badge = stringResource(if (moment.isNow) R.string.design_now else R.string.design_latest)
    Row(
        horizontalArrangement = Arrangement.spacedBy(Space.pt8),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        JRText(
            text = title,
            style = JRTextStyle.TitleToday,
            color = JRColor.OnDark.color,
            modifier = Modifier.weight(1f).padding(end = Space.pt8).semantics { heading() },
        )
        Box(
            modifier =
                Modifier
                    .background(JRColor.AccentStrong.color, CircleShape)
                    .heightIn(min = 24.dp)
                    .padding(horizontal = Space.pt10),
            contentAlignment = Alignment.Center,
        ) {
            JRText(badge, JRTextStyle.Badge, JRColor.OnColored.color)
        }
    }
}

@Composable
fun HistoryTimeline(
    moments: HistoryMoments,
    modifier: Modifier = Modifier,
    isAnimated: Boolean = true,
    onNearby: (() -> Unit)? = null,
) {
    Box(
        modifier
            .fillMaxWidth()
            .background(JRColor.Surface.color, ContinuousShape(Radius.pt18))
            .padding(start = Space.pt18, top = Space.pt24, end = Space.pt18, bottom = Space.pt8),
    ) {
        TimelineTrack(Modifier.matchParentSize())
        Column(Modifier.fillMaxWidth()) {
            moments.past.forEachIndexed { index, event ->
                TimelineEventRow(event, TimelineEra.index(index, moments.past.size))
            }
            moments.present?.let { present ->
                Row(
                    modifier =
                        Modifier.padding(bottom = if (moments.upcoming.isEmpty()) Space.pt16 else Space.pt28),
                    horizontalArrangement = Arrangement.spacedBy(9.dp),
                ) {
                    NowMarker(isAnimated && present.isNow, Modifier.offset(x = (-9).dp))
                    PresentCard(present, onNearby)
                }
            }
            for (event in moments.upcoming) TimelineEventRow(event, TimelineEra.dots.lastIndex)
        }
    }
}
