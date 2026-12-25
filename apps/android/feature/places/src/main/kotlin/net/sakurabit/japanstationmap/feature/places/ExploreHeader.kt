package net.sakurabit.japanstationmap.feature.places

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.PlaceSummary
import net.sakurabit.japanstationmap.core.data.StationDetail
import net.sakurabit.japanstationmap.core.design.Eyebrow
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.RailLine
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.resolved

data class ExploreTrack(val line: RailLine, val points: List<Coordinate>)

data class ExploreSurroundings(
    val station: StationDetail,
    val places: List<PlaceSummary>,
    val tracks: List<ExploreTrack>,
)

data class ExploreHeaderFrame(
    val topInset: Dp,
    val openMapWidth: Dp = ExploreMapFrame.OPEN_MAP_WIDTH.dp,
    val showsMap: Boolean = true,
)

@Composable
fun ExploreHeader(around: ExploreSurroundings, frame: ExploreHeaderFrame, modifier: Modifier = Modifier) {
    Column(
        modifier = modifier.fillMaxWidth().testTag("explore.header"),
        verticalArrangement = Arrangement.spacedBy(Space.pt20),
    ) {
        ExploreHeaderMap(around, frame)
        Column(Modifier.padding(horizontal = Space.pt20), verticalArrangement = Arrangement.spacedBy(Space.pt4)) {
            Eyebrow(exploreEyebrow(around.station.summary.name).resolved(), JRColor.TextSecondary.color)
            JRText(
                text = stringResource(R.string.explore_title),
                style = JRTextStyle.TitlePage,
                color = JRColor.Ink.color,
                modifier = Modifier.semantics { heading() },
            )
        }
    }
}

fun exploreEyebrow(station: LocalizedText): LocalizedText =
    LocalizedText("${station.japanese}の近く", "Near ${station.english}")

@Composable
private fun ExploreHeaderMap(around: ExploreSurroundings, frame: ExploreHeaderFrame) {
    val height = Modifier.fillMaxWidth().height(frame.topInset + ExploreMapFrame.BODY_HEIGHT.dp)
    if (!frame.showsMap) {
        Box(height.background(JRColor.MapBg.color))
        return
    }
    BoxWithConstraints(height) {
        val width = maxWidth.value.toDouble()
        val plan = remember(around, frame, width) {
            val space = ExploreMapFrame(width, frame.topInset.value.toDouble(), frame.openMapWidth.value.toDouble())
            ExploreMapPlan.of(around.station.summary.coordinate, around.places, space)
        }
        ExploreMap(around, plan)
    }
}
