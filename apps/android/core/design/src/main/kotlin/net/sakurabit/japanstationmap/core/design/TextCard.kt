package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import net.sakurabit.japanstationmap.core.data.LocalizedText

@Composable
fun SectionTitle(
    title: String,
    modifier: Modifier = Modifier,
) {
    JRText(title, JRTextStyle.Heading, JRColor.Ink.color, modifier.semantics { heading() })
}

@Composable
fun Prose(
    text: LocalizedText,
    modifier: Modifier = Modifier,
) {
    JRText(text.resolved(), JRTextStyle.BodyLong, JRColor.TextBody.color, modifier.fillMaxWidth())
}

@Composable
fun TextCard(
    paragraphs: List<LocalizedText>,
    modifier: Modifier = Modifier,
) {
    Column(
        modifier =
            modifier
                .background(JRColor.Surface.color, ContinuousShape(Radius.pt18))
                .padding(Space.pt18),
        verticalArrangement = Arrangement.spacedBy(Space.pt12),
    ) {
        for (paragraph in paragraphs) Prose(paragraph)
    }
}
