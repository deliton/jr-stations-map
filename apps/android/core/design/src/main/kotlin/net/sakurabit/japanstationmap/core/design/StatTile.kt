package net.sakurabit.japanstationmap.core.design

import android.icu.text.NumberFormat
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.semantics
import net.sakurabit.japanstationmap.core.data.TravelDistance
import net.sakurabit.japanstationmap.core.data.YearSpan

sealed interface StatValue {
    data class Year(
        val years: YearSpan,
    ) : StatValue

    data class Count(
        val count: Int,
    ) : StatValue

    data class Distance(
        val distance: TravelDistance,
    ) : StatValue
}

@Composable
fun StatValue.text(): String =
    when (this) {
        is StatValue.Year -> years.text()
        is StatValue.Count -> NumberFormat.getIntegerInstance(appLocale()).format(count)
        is StatValue.Distance -> distance.text()
    }

data class Stat(
    val id: String,
    val label: String,
    val value: StatValue,
)

@Composable
fun StatTile(
    stat: Stat,
    modifier: Modifier = Modifier,
) {
    Column(
        modifier =
            modifier
                .fillMaxWidth()
                .background(JRColor.Surface.color, ContinuousShape(Radius.pt14))
                .padding(Space.pt12)
                .semantics(mergeDescendants = true) {},
        verticalArrangement = Arrangement.spacedBy(Space.pt2),
    ) {
        JRText(stat.label, JRTextStyle.SmallLabel, JRColor.TextSecondary.color)
        JRText(stat.value.text(), JRTextStyle.StatValue, JRColor.Ink.color)
    }
}

@Composable
fun StatGrid(
    stats: List<Stat>,
    modifier: Modifier = Modifier,
) {
    val gap = Arrangement.spacedBy(Space.pt8)
    if (isAccessibilitySize()) {
        Column(modifier, verticalArrangement = gap) {
            for (stat in stats) StatTile(stat)
        }
    } else {
        Row(modifier, horizontalArrangement = gap, verticalAlignment = Alignment.CenterVertically) {
            for (stat in stats) StatTile(stat, Modifier.weight(1f))
        }
    }
}
