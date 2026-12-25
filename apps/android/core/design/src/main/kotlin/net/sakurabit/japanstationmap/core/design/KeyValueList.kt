package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.LocalizedText

data class KeyValue(
    val key: LocalizedText,
    val value: LocalizedText,
)

@Composable
fun KeyValueList(
    rows: List<KeyValue>,
    modifier: Modifier = Modifier,
) {
    Column(modifier.cardSurface()) {
        for (row in rows) {
            KeyValueRow(row, Modifier.dividedFrom(row != rows.last()))
        }
    }
}

@Composable
private fun KeyValueRow(
    row: KeyValue,
    modifier: Modifier,
) {
    val frame =
        modifier
            .fillMaxWidth()
            .semantics(mergeDescendants = true) {}
            .padding(vertical = Space.pt14, horizontal = Space.pt16)
    if (isAccessibilitySize()) {
        Column(frame, verticalArrangement = Arrangement.spacedBy(Space.pt4)) {
            KeyText(row, Modifier)
            ValueText(row, Modifier.fillMaxWidth())
        }
    } else {
        Row(frame, horizontalArrangement = Arrangement.spacedBy(Space.pt14)) {
            KeyText(row, Modifier.width(88.dp))
            ValueText(row, Modifier.weight(1f))
        }
    }
}

@Composable
private fun KeyText(
    row: KeyValue,
    modifier: Modifier,
) {
    JRText(row.key.resolved(), JRTextStyle.CaptionStrong, JRColor.TextSecondary.color, modifier)
}

@Composable
private fun ValueText(
    row: KeyValue,
    modifier: Modifier,
) {
    JRText(row.value.resolved(), JRTextStyle.BodyCompact, JRColor.Ink.color, modifier)
}

@Composable
fun Modifier.cardSurface(): Modifier =
    fillMaxWidth().clip(ContinuousShape(Radius.pt18)).background(JRColor.Surface.color)

@Composable
fun Modifier.dividedFrom(isDivided: Boolean): Modifier =
    if (isDivided) bottomDivider(JRColor.Divider.color) else this
