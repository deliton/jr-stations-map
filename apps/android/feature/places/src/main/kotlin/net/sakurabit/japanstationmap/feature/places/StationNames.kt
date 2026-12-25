package net.sakurabit.japanstationmap.feature.places

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.hideFromAccessibility
import androidx.compose.ui.semantics.semantics
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.SharedLine
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.counterpart
import net.sakurabit.japanstationmap.core.design.resolved

@Composable
internal fun StationNames(name: LocalizedText, modifier: Modifier = Modifier) {
    val ink = JRColor.Ink.color
    SharedLine(Space.pt6, modifier) {
        JRText(name.resolved(), JRTextStyle.CardTitle, ink)
        JRText(
            text = name.counterpart(),
            style = JRTextStyle.JpResult,
            color = ink,
            modifier = Modifier.semantics { hideFromAccessibility() }
        )
    }
}
