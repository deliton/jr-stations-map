package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.hideFromAccessibility
import androidx.compose.ui.semantics.semantics
import net.sakurabit.japanstationmap.core.data.LocalizedText
import java.util.Locale

data class TitleBlockStyle(
    val eyebrow: JRTextStyle,
    val eyebrowColor: JRColor,
    val name: JRTextStyle,
) {
    companion object {
        val station = TitleBlockStyle(JRTextStyle.Eyebrow, JRColor.TextSecondary, JRTextStyle.TitleStation)
        val place = TitleBlockStyle(JRTextStyle.EyebrowStrong, JRColor.HistoryText, JRTextStyle.TitlePlace)
    }
}

data class TitleBlockText(
    val eyebrow: LocalizedText,
    val name: LocalizedText,
    val subtitle: LocalizedText? = null,
)

@Composable
fun Eyebrow(
    text: String,
    color: Color,
    modifier: Modifier = Modifier,
    style: JRTextStyle = JRTextStyle.Eyebrow,
) {
    JRText(
        text = text.uppercase(Locale.ROOT),
        style = style,
        color = color,
        modifier = modifier.semantics { contentDescription = text },
    )
}

@Composable
fun TitleBlock(
    text: TitleBlockText,
    modifier: Modifier = Modifier,
    style: TitleBlockStyle = TitleBlockStyle.station,
) {
    Column(
        modifier =
            modifier
                .fillMaxWidth()
                .padding(start = Space.pt20, end = Space.pt20, top = Space.pt20),
        verticalArrangement = Arrangement.spacedBy(Space.pt4),
    ) {
        Eyebrow(text.eyebrow.resolved(), style.eyebrowColor.color, style = style.eyebrow)
        FlowLayout(Space.pt12) {
            JRText(text.name.resolved(), style.name, JRColor.Ink.color, Modifier.semantics { heading() })
            JRText(
                text = text.name.counterpart(),
                style = JRTextStyle.JpTitle,
                color = JRColor.Ink.color,
                modifier = Modifier.semantics { hideFromAccessibility() },
            )
        }
        text.subtitle?.let { JRText(it.resolved(), JRTextStyle.Subtitle, JRColor.TextLabel.color) }
    }
}
