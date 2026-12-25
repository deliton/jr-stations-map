package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.compose.ui.geometry.Size as DrawSize

@Composable
fun Spinner(modifier: Modifier = Modifier) {
    val progress = LocalLoopProgress.current
    val track = JRColor.AccentTrack.color
    val accent = JRColor.Accent.color
    Box(
        modifier.size(14.dp).drawBehind {
            val width = 2.dp.toPx()
            val side = size.minDimension - width
            val corner = Offset(width / 2, width / 2)
            val start = -135f + 360f * (progress?.invoke() ?: 0f)
            drawCircle(track, radius = side / 2, style = Stroke(width))
            drawArc(accent, start, 90f, false, corner, DrawSize(side, side), style = Stroke(width))
        },
    )
}

@Composable
fun searchSummary(
    count: Int,
    query: String,
): String = pluralStringResource(R.plurals.design_search_summary, count, query, count)

@Composable
fun SearchStatusLine(
    text: String,
    modifier: Modifier = Modifier,
    isLoading: Boolean = false,
) {
    Row(
        modifier =
            modifier
                .fillMaxWidth()
                .padding(start = Space.pt16, top = Space.pt12, end = Space.pt16)
                .semantics(mergeDescendants = true) {},
        horizontalArrangement = Arrangement.spacedBy(Space.pt8),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (isLoading) Spinner()
        JRText(text, JRTextStyle.Status, JRColor.TextSecondary.color)
    }
}

@Composable
fun SearchLoadingState(
    query: String,
    modifier: Modifier = Modifier,
    isAnimated: Boolean = true,
) {
    Column(modifier.fillMaxWidth().background(JRColor.Surface.color).padding(bottom = Space.pt8)) {
        Spinning(isAnimated) {
            SearchStatusLine(stringResource(R.string.design_searching, query), isLoading = true)
        }
        SearchSectionHeader(stringResource(R.string.design_layer_stations), isLoading = true)
        Shimmering(isAnimated) {
            Column {
                SkeletonResultRow(0.58f, 0.82f)
                SkeletonResultRow(0.44f, 0.52f)
            }
        }
    }
}

@Composable
fun SearchEmptyState(
    query: String,
    modifier: Modifier = Modifier,
) {
    JRText(
        text = stringResource(R.string.design_search_empty, query),
        style = JRTextStyle.BodyIntro,
        color = JRColor.TextSecondary.color,
        modifier =
            modifier
                .fillMaxWidth()
                .background(JRColor.Surface.color)
                .padding(vertical = Space.pt32, horizontal = Space.pt24),
        fit = TextFit.centered,
    )
}
