package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.wrapContentWidth
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.drawWithCache
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.LocalizedText

@Composable
fun PhotoPlaceholder(modifier: Modifier = Modifier) {
    val start = JRColor.PhotoPlaceholderStart.color
    val middle = JRColor.PhotoPlaceholderMid.color
    val end = JRColor.PhotoPlaceholderEnd.color
    Box(
        modifier.drawWithCache {
            val brush =
                Brush.linearGradient(
                    0f to start,
                    0.55f to middle,
                    1f to end,
                    start = Offset(size.width * 0.32f, 0f),
                    end = Offset(size.width * 0.68f, size.height)
                )
            onDrawBehind { drawRect(brush) }
        }
    )
}

@Composable
fun EmptyPhoto(icon: JRIcons, size: Dp, modifier: Modifier = Modifier) {
    Box(modifier, contentAlignment = Alignment.Center) {
        PhotoPlaceholder(Modifier.matchParentSize())
        JRIcon(icon, size, JRColor.OnDarkSecondary.color)
    }
}

@Composable
fun PhotoCounter(index: Int, total: Int, modifier: Modifier = Modifier) {
    val label = stringResource(R.string.design_photo_position, index, total)
    JRText(
        text = "$index / $total",
        style = JRTextStyle.Label,
        color = JRColor.OnDark.color,
        modifier =
            modifier
                .clearAndSetSemantics { contentDescription = label }
                .background(JRColor.ChromeOverlayStrong.color, ContinuousShape(Radius.pt10))
                .padding(vertical = Space.pt6, horizontal = Space.pt10)
    )
}

@Composable
fun PagerDots(count: Int, current: Int, modifier: Modifier = Modifier) {
    val label = stringResource(R.string.design_page_position, current + 1, count)
    Row(
        modifier = modifier.clearAndSetSemantics { contentDescription = label },
        horizontalArrangement = Arrangement.spacedBy(Space.pt6)
    ) {
        repeat(count) { index ->
            val isCurrent = index == current
            val color = if (isCurrent) JRColor.PagerActive.color else JRColor.PagerInactive.color
            Box(Modifier.size(if (isCurrent) 18.dp else 6.dp, 6.dp).background(color, ContinuousShape(Radius.pt3)))
        }
    }
}

enum class PhotoHeroStyle {
    Station,
    Place
}

data class PhotoThumb(val caption: LocalizedText, val icon: JRIcons)

@Composable
fun PhotoHero(style: PhotoHeroStyle, current: Int, count: Int, onBack: () -> Unit, modifier: Modifier = Modifier) {
    val frame =
        when (style) {
            PhotoHeroStyle.Station -> Modifier.height(260.dp)
            PhotoHeroStyle.Place -> Modifier.aspectRatio(4f / 3f)
        }
    Box(modifier.fillMaxWidth().then(frame).clipToBounds()) {
        PhotoPlaceholder(Modifier.matchParentSize())
        JRIconButton(
            icon = JRIcons.Back,
            label = stringResource(R.string.design_back),
            kind = JRIconButtonKind.floating,
            onClick = onBack,
            modifier = Modifier.align(Alignment.TopStart).padding(Space.pt16)
        )
        PhotoCounter(current + 1, count, Modifier.align(Alignment.TopEnd).padding(Space.pt16))
        PagerDots(count, current, Modifier.align(Alignment.BottomCenter).padding(bottom = Space.pt14))
    }
}

@Composable
fun Modifier.selectionRing(isSelected: Boolean): Modifier {
    if (!isSelected) return this
    val ink = JRColor.Ink.color
    return drawBehind {
        val outset = 1.dp.toPx()
        val box = Rect(-outset, -outset, size.width + outset, size.height + outset)
        val path = continuousPath(box, CornerRadii(Radius.pt11.toPx()))
        drawPath(path, ink, style = Stroke(2.dp.toPx()))
    }
}

@Composable
fun PhotoThumbnail(thumb: PhotoThumb, isSelected: Boolean, onSelect: () -> Unit, modifier: Modifier = Modifier) {
    val color = JRColor.TextLabel.color
    PlainButton(onSelect, modifier.width(82.dp).semantics { selected = isSelected }) {
        Column(verticalArrangement = Arrangement.spacedBy(Space.pt5)) {
            PhotoPlaceholder(
                Modifier
                    .fillMaxWidth()
                    .aspectRatio(4f / 3f)
                    .selectionRing(isSelected)
                    .clip(ContinuousShape(Radius.pt10))
            )
            Row(
                horizontalArrangement = Arrangement.spacedBy(Space.pt5),
                verticalAlignment = Alignment.CenterVertically
            ) {
                JRIcon(thumb.icon, Size.iconXS, color)
                JRText(thumb.caption.resolved(), JRTextStyle.SmallLabel, color, fit = TextFit.oneLine)
            }
        }
    }
}

data class GalleryPhotos(val thumbs: List<PhotoThumb>, val current: Int)

@Composable
fun PhotoGallery(
    style: PhotoHeroStyle,
    photos: GalleryPhotos,
    onSelect: (Int) -> Unit,
    onBack: () -> Unit,
    modifier: Modifier = Modifier
) {
    Column(
        modifier = modifier.padding(bottom = Space.pt16),
        verticalArrangement = Arrangement.spacedBy(Space.pt12)
    ) {
        PhotoHero(style, photos.current, photos.thumbs.size, onBack)
        Row(
            modifier =
                Modifier
                    .wrapContentWidth(Alignment.CenterHorizontally, unbounded = true)
                    .padding(horizontal = Space.pt16),
            horizontalArrangement = Arrangement.spacedBy(Space.pt8)
        ) {
            photos.thumbs.forEachIndexed { index, thumb ->
                PhotoThumbnail(thumb, index == photos.current, { onSelect(index) })
            }
        }
    }
}
