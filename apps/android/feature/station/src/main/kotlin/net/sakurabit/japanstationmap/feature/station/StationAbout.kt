package net.sakurabit.japanstationmap.feature.station

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.StationDetail
import net.sakurabit.japanstationmap.core.data.TownFact
import net.sakurabit.japanstationmap.core.data.YearSpan
import net.sakurabit.japanstationmap.core.design.ContinuousShape
import net.sakurabit.japanstationmap.core.design.Eyebrow
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRIcons
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.NavCard
import net.sakurabit.japanstationmap.core.design.NavCardStyle
import net.sakurabit.japanstationmap.core.design.NavCardText
import net.sakurabit.japanstationmap.core.design.Prose
import net.sakurabit.japanstationmap.core.design.Radius
import net.sakurabit.japanstationmap.core.design.SectionTitle
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.Stat
import net.sakurabit.japanstationmap.core.design.StatValue
import net.sakurabit.japanstationmap.core.design.resolved

@Composable
internal fun stationStats(detail: StationDetail, lineCount: Int): List<Stat> = listOfNotNull(
    detail.openedYear?.let { yearStat("opened", stringResource(R.string.station_opened), it) },
    detail.buildingYear?.let { yearStat("building", stringResource(R.string.station_building), it) },
    lineCount.takeIf { it > 0 }?.let {
        Stat(id = "jr-lines", label = stringResource(R.string.station_jr_lines), value = StatValue.Count(it))
    }
)

private fun yearStat(id: String, label: String, year: Int) =
    Stat(id = id, label = label, value = StatValue.Year(YearSpan(year)))

@Composable
internal fun StationAboutSection(about: LocalizedText?, fact: TownFact?) {
    if (about != null) {
        Column(
            modifier = Modifier.padding(horizontal = Space.pt4),
            verticalArrangement = Arrangement.spacedBy(Space.pt10)
        ) {
            SectionTitle(stringResource(R.string.station_about))
            Prose(about, Modifier.testTag("station.about"))
        }
    }
    if (fact != null) {
        TownFactCard(fact)
    }
}

@Composable
internal fun TownFactCard(fact: TownFact) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .testTag("station.fact")
            .background(JRColor.Surface.color, ContinuousShape(Radius.pt18))
            .padding(Space.pt18),
        verticalArrangement = Arrangement.spacedBy(Space.pt6)
    ) {
        Eyebrow(stringResource(R.string.station_fact), JRColor.HistoryText.color)
        JRText(
            text = fact.town.resolved(),
            style = JRTextStyle.Term,
            color = JRColor.Ink.color,
            modifier = Modifier.semantics { heading() }
        )
        JRText(text = fact.text.resolved(), style = JRTextStyle.Body, color = JRColor.TextBody.color)
    }
}

@Composable
internal fun StationLinks(content: StationContent, onShow: (StationSection) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(Space.pt10)) {
        if (content.hasHistory) {
            NavCard(
                text = NavCardText(
                    title = stringResource(R.string.station_history_title),
                    subtitle = stringResource(R.string.station_history_subtitle),
                    icon = JRIcons.ClockHistory
                ),
                style = NavCardStyle.dark,
                onClick = { onShow(StationSection.History) },
                modifier = Modifier.testTag("station.history")
            )
        }
        if (content.hasPlaces) {
            NavCard(
                text = NavCardText(
                    title = stringResource(R.string.station_nearby_title),
                    subtitle = stringResource(R.string.station_nearby_subtitle),
                    icon = JRIcons.Walker
                ),
                style = NavCardStyle.light,
                onClick = { onShow(StationSection.Explore) },
                modifier = Modifier.testTag("station.nearby")
            )
        }
    }
}
