package net.sakurabit.japanstationmap.feature.map

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.hideFromAccessibility
import androidx.compose.ui.semantics.semantics
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.TownFact
import net.sakurabit.japanstationmap.core.design.BottomSheet
import net.sakurabit.japanstationmap.core.design.CreditsFooter
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRIconButton
import net.sakurabit.japanstationmap.core.design.JRIconButtonKind
import net.sakurabit.japanstationmap.core.design.JRIcons
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.ScreenCredits
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.TextFit
import net.sakurabit.japanstationmap.core.design.counterpart
import net.sakurabit.japanstationmap.core.design.isAccessibilitySize
import net.sakurabit.japanstationmap.core.design.resolved

@Composable
fun MapAreaSheet(
    fact: TownFact,
    onClose: () -> Unit,
    modifier: Modifier = Modifier,
    creditsOpen: Boolean = false,
) {
    BottomSheet(
        modifier = modifier.testTag("map.area"),
        header = { AreaHeader(fact.town, onClose) },
    ) {
        JRText(fact.text.resolved(), JRTextStyle.Body, JRColor.TextBody.color, Modifier.fillMaxWidth())
        CreditsFooter(ScreenCredits.of(sources = listOfNotNull(fact.source)), startsOpen = creditsOpen)
    }
}

@Composable
private fun AreaHeader(
    town: LocalizedText,
    onClose: () -> Unit,
) {
    Row {
        TownNames(town, Modifier.weight(1f).padding(end = Space.pt20).alignByBaseline())
        JRIconButton(
            icon = JRIcons.Close,
            label = stringResource(R.string.map_close),
            kind = JRIconButtonKind.plain,
            onClick = onClose,
            modifier = Modifier.testTag("map.area.close").alignBy { it.measuredHeight },
        )
    }
}

@Composable
private fun TownNames(
    town: LocalizedText,
    modifier: Modifier,
) {
    val isLarge = isAccessibilitySize()
    val fit = TextFit(maxLines = if (isLarge) 2 else 1, minScale = SheetFrame.SMALLEST_NAME)
    val names: @Composable () -> Unit = {
        JRText(
            text = town.resolved(),
            style = JRTextStyle.TitleSheet,
            color = JRColor.Ink.color,
            modifier = Modifier.semantics { heading() },
            fit = fit,
        )
        JRText(
            text = town.counterpart(),
            style = JRTextStyle.JpSheet,
            color = JRColor.Ink.color,
            modifier = Modifier.semantics { hideFromAccessibility() },
            fit = fit,
        )
    }
    if (isLarge) Column(modifier) { names() } else SqueezedPair(Space.pt10, modifier) { names() }
}
