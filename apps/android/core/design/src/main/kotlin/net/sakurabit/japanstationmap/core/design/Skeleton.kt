package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.geometry.Size as DrawSize

@Composable
fun SkeletonBlock(
    height: Dp,
    radius: Dp,
    modifier: Modifier = Modifier,
) {
    val base = JRColor.SkeletonBase.color
    val bright = JRColor.SkeletonHighlight.color
    val phase = LocalLoopProgress.current
    Box(
        modifier
            .height(height)
            .clip(ContinuousShape(radius))
            .background(base)
            .drawBehind {
                if (phase == null) return@drawBehind
                val band = size.width * 2
                val left = size.width * (0.5f - 2 * phase()) - size.width / 2
                drawRect(
                    brush = Brush.horizontalGradient(listOf(base, bright, base), startX = left, endX = left + band),
                    topLeft = Offset(left, 0f),
                    size = DrawSize(band, size.height),
                )
            },
    )
}

@Composable
fun SkeletonLines(
    first: Float,
    second: Float,
    modifier: Modifier = Modifier,
) {
    Column(modifier.fillMaxWidth().height(30.dp), verticalArrangement = Arrangement.spacedBy(Space.pt6)) {
        SkeletonBlock(14.dp, 7.dp, Modifier.fillMaxWidth(first))
        SkeletonBlock(10.dp, 5.dp, Modifier.fillMaxWidth(second))
    }
}

@Composable
fun SkeletonResultRow(
    first: Float,
    second: Float,
    modifier: Modifier = Modifier,
) {
    Row(
        modifier = modifier.padding(vertical = Space.pt10, horizontal = Space.pt16),
        horizontalArrangement = Arrangement.spacedBy(Space.pt12),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        SkeletonBlock(Size.tile, Radius.pt12, Modifier.width(Size.tile))
        SkeletonLines(first, second, Modifier.weight(1f))
        SkeletonBlock(12.dp, Radius.pt6, Modifier.width(38.dp))
    }
}

private val resultWidths =
    listOf(0.58f to 0.82f, 0.44f to 0.52f, 0.36f to 0.64f, 0.50f to 0.34f, 0.54f to 0.40f, 0.62f to 0.70f)

@Composable
fun SkeletonResults(
    modifier: Modifier = Modifier,
    rows: Int = 3,
) {
    Column(modifier.fillMaxWidth().background(JRColor.Surface.color)) {
        repeat(rows) { index ->
            val (first, second) = resultWidths[index % resultWidths.size]
            SkeletonResultRow(first, second)
        }
    }
}

@Composable
fun SkeletonStatGrid(modifier: Modifier = Modifier) {
    val surface = JRColor.Surface.color
    Row(modifier, horizontalArrangement = Arrangement.spacedBy(Space.pt8)) {
        repeat(3) {
            Column(
                modifier =
                    Modifier
                        .weight(1f)
                        .background(surface, ContinuousShape(Radius.pt14))
                        .padding(Space.pt12)
                        .height(36.dp),
                verticalArrangement = Arrangement.spacedBy(Space.pt8),
            ) {
                SkeletonBlock(10.dp, 5.dp, Modifier.fillMaxWidth(0.6f))
                SkeletonBlock(18.dp, Radius.pt6, Modifier.fillMaxWidth(0.5f))
            }
        }
    }
}

@Composable
fun SkeletonListCard(
    modifier: Modifier = Modifier,
    rows: Int = 2,
) {
    Column(modifier.cardSurface()) {
        repeat(rows) { index ->
            Row(
                modifier =
                    Modifier
                        .dividedFrom(index < rows - 1)
                        .padding(vertical = Space.pt14, horizontal = Space.pt16),
                horizontalArrangement = Arrangement.spacedBy(Space.pt14),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                SkeletonBlock(36.dp, Radius.pt3, Modifier.width(6.dp))
                SkeletonLines(0.5f, 0.7f, Modifier.weight(1f))
            }
        }
    }
}

@Composable
fun StationSkeletonPage(modifier: Modifier = Modifier) {
    Column(modifier, verticalArrangement = Arrangement.spacedBy(Space.pt16)) {
        SkeletonBlock(260.dp, 0.dp, Modifier.fillMaxWidth())
        SkeletonLines(0.4f, 0.7f, Modifier.padding(horizontal = Space.pt20))
        SkeletonStatGrid(Modifier.padding(horizontal = Space.pt16))
        SkeletonListCard(Modifier.padding(horizontal = Space.pt16), rows = 3)
    }
}
