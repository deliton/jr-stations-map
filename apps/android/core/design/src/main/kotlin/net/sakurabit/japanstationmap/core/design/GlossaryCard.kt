package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.hideFromAccessibility
import androidx.compose.ui.semantics.semantics
import net.sakurabit.japanstationmap.core.data.LocalizedText

data class GlossaryTerm(
    val term: LocalizedText,
    val definition: LocalizedText,
) {
    val id: String get() = term.japanese
}

@Composable
fun GlossaryCard(
    entry: GlossaryTerm,
    modifier: Modifier = Modifier,
) {
    Column(
        modifier =
            modifier
                .fillMaxWidth()
                .background(JRColor.Surface.color, ContinuousShape(Radius.pt16))
                .padding(Space.pt16)
                .semantics(mergeDescendants = true) {},
        verticalArrangement = Arrangement.spacedBy(Space.pt6),
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(Space.pt10)) {
            JRText(entry.term.resolved(), JRTextStyle.Term, JRColor.Ink.color, Modifier.alignByBaseline())
            if (entry.term.english != entry.term.japanese) {
                JRText(
                    text = entry.term.counterpart(),
                    style = JRTextStyle.JpTerm,
                    color = JRColor.HistoryText.color,
                    modifier = Modifier.alignByBaseline().semantics { hideFromAccessibility() },
                )
            }
        }
        JRText(entry.definition.resolved(), JRTextStyle.BodyCompact, JRColor.TextBody.color)
    }
}

@Composable
fun GlossaryList(
    entries: List<GlossaryTerm>,
    modifier: Modifier = Modifier,
) {
    Column(modifier, verticalArrangement = Arrangement.spacedBy(Space.pt10)) {
        Row(Modifier.fillMaxWidth().padding(horizontal = Space.pt4)) {
            SectionTitle(
                title = stringResource(R.string.design_glossary),
                modifier = Modifier.weight(1f).padding(end = Space.pt16).alignByBaseline(),
            )
            JRText(
                text = pluralStringResource(R.plurals.design_glossary_terms, entries.size, entries.size),
                style = JRTextStyle.Caption,
                color = JRColor.TextSecondary.color,
                modifier = Modifier.alignByBaseline(),
            )
        }
        for (entry in entries) GlossaryCard(entry)
    }
}
