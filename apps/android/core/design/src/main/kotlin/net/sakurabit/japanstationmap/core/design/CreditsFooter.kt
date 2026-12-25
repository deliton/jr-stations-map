package net.sakurabit.japanstationmap.core.design

import androidx.annotation.StringRes
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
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
import androidx.compose.ui.semantics.hideFromAccessibility
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLinkStyles
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.withLink

@Composable
fun CreditsFooter(
    credits: ScreenCredits,
    modifier: Modifier = Modifier,
    startsOpen: Boolean = false,
) {
    if (credits.isEmpty) return
    var isOpen by rememberSaveable { mutableStateOf(startsOpen) }
    val isStill = reduceMotion()
    Column(modifier.fillMaxWidth().testTag("screenCredits").padding(horizontal = Space.pt4)) {
        CreditsToggle(isOpen, isStill) { isOpen = !isOpen }
        AnimatedVisibility(
            visible = isOpen,
            enter =
                fadeIn(Motion.respecting(isStill, Motion.snappy())) +
                    expandVertically(Motion.respecting(isStill, Motion.snappy()), Alignment.Top),
            exit =
                fadeOut(Motion.respecting(isStill, Motion.snappy())) +
                    shrinkVertically(Motion.respecting(isStill, Motion.snappy()), Alignment.Top),
        ) {
            CreditList(credits.lines)
        }
    }
}

@Composable
private fun CreditsToggle(
    isOpen: Boolean,
    isStill: Boolean,
    onClick: () -> Unit,
) {
    val color = JRColor.TextSecondary.color
    val state = stringResource(if (isOpen) R.string.design_expanded else R.string.design_collapsed)
    val turn by animateFloatAsState(
        targetValue = if (isOpen) -90f else 90f,
        animationSpec = Motion.respecting(isStill, Motion.snappy()),
        label = "credits",
    )
    PlainButton(
        onClick = onClick,
        modifier =
            Modifier
                .fillMaxWidth()
                .testTag("screenCredits.toggle")
                .semantics { stateDescription = state },
    ) {
        Row(
            modifier = Modifier.heightIn(min = Size.hit),
            horizontalArrangement = Arrangement.spacedBy(Space.pt6),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            JRText(stringResource(R.string.design_credits), JRTextStyle.CaptionStrong, color)
            JRIcon(JRIcons.ChevronRight, Size.iconXS, color, Modifier.rotate(turn))
        }
    }
}

@Composable
private fun CreditList(lines: List<CreditLine>) {
    val color = JRColor.TextSecondary.color
    Column(
        modifier = Modifier.testTag("screenCredits.list").padding(top = Space.pt4, bottom = Space.pt8),
        verticalArrangement = Arrangement.spacedBy(Space.pt6),
    ) {
        for (line in lines) {
            Row(horizontalArrangement = Arrangement.spacedBy(Space.pt6)) {
                JRText(
                    text = "•",
                    style = JRTextStyle.Meta,
                    color = color,
                    modifier = Modifier.alignByBaseline().semantics { hideFromAccessibility() },
                )
                JRText(
                    text = line.wording(),
                    style = JRTextStyle.Meta,
                    color = color,
                    modifier = Modifier.weight(1f).alignByBaseline().testTag("credit.${line.kind.identifier}"),
                )
            }
        }
    }
}

@get:StringRes
private val CreditLine.Kind.wording: Int
    get() =
        when (this) {
            CreditLine.Kind.Photo -> R.string.design_credit_photo
            CreditLine.Kind.Text -> R.string.design_credit_text
            CreditLine.Kind.OpenStreetMap -> R.string.design_credit_places
            CreditLine.Kind.LineShapes -> R.string.design_credit_line_shapes
        }

@Composable
private fun CreditLine.wording(): AnnotatedString {
    val links = if (kind == CreditLine.Kind.LineShapes) listOf(license) else listOf(name, license)
    val marks = links.indices.map { "\u0000$it\u0000" }
    return linked(stringResource(kind.wording, *marks.toTypedArray()), links)
}

private val underlined = TextLinkStyles(SpanStyle(textDecoration = TextDecoration.Underline))

internal fun linked(
    text: String,
    links: List<CreditLink>,
): AnnotatedString =
    buildAnnotatedString {
        text.split("\u0000").forEachIndexed { index, part ->
            val link = if (index % 2 == 1) links[part.toInt()] else CreditLink(part)
            if (link.url == null) {
                append(link.text)
            } else {
                withLink(LinkAnnotation.Url(link.url, underlined)) { append(link.text) }
            }
        }
    }
