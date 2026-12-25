package net.sakurabit.japanstationmap.feature.places

import androidx.compose.foundation.gestures.animateScrollBy
import androidx.compose.foundation.gestures.scrollBy
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.progressBarRangeInfo
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.setProgress
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.Photo
import net.sakurabit.japanstationmap.core.design.CachedPhoto
import net.sakurabit.japanstationmap.core.design.ContinuousShape
import net.sakurabit.japanstationmap.core.design.EmptyPhoto
import net.sakurabit.japanstationmap.core.design.JRIcons
import net.sakurabit.japanstationmap.core.design.Motion
import net.sakurabit.japanstationmap.core.design.PagerDots
import net.sakurabit.japanstationmap.core.design.PhotoFallback
import net.sakurabit.japanstationmap.core.design.PhotoPages
import net.sakurabit.japanstationmap.core.design.PlainButton
import net.sakurabit.japanstationmap.core.design.Radius
import net.sakurabit.japanstationmap.core.design.Size
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.reduceMotion
import net.sakurabit.japanstationmap.core.design.resolved
import net.sakurabit.japanstationmap.core.design.selectionRing
import kotlin.math.roundToInt

@Composable
fun PlacePhotoCarousel(
    photos: List<Photo>,
    icon: JRIcons,
    modifier: Modifier = Modifier,
    selected: Int = 0,
) {
    var index by rememberSaveable { mutableIntStateOf(PhotoPager(photos.size, selected).index) }
    val pager = PhotoPager(photos.size, index)
    Column(modifier, verticalArrangement = Arrangement.spacedBy(Space.pt12)) {
        BigPhoto(photos, icon, pager, onSelect = { index = pager.select(it).index })
        if (photos.size > 1) {
            PlacePhotoThumbs(photos, icon, pager.index, onSelect = { index = pager.select(it).index })
        }
    }
}

@Composable
private fun BigPhoto(photos: List<Photo>, icon: JRIcons, pager: PhotoPager, onSelect: (Int) -> Unit) {
    val label = photoLabel(photos, pager.index)
    Box(
        Modifier
            .fillMaxWidth()
            .aspectRatio(4f / 3f)
            .clipToBounds()
            .testTag("place.photos")
            .clearAndSetSemantics {
                contentDescription = label
                adjustable(pager, onSelect)
            },
    ) {
        if (photos.isEmpty()) {
            EmptyPhoto(icon, Size.emptyPhotoIcon, Modifier.fillMaxSize())
        } else {
            PhotoPages(photos, pager.index, onSelect, icon, Modifier.fillMaxSize())
        }
        if (photos.size > 1) {
            PagerDots(photos.size, pager.index, Modifier.align(Alignment.BottomCenter).padding(bottom = Space.pt14))
        }
    }
}

private fun androidx.compose.ui.semantics.SemanticsPropertyReceiver.adjustable(
    pager: PhotoPager,
    onSelect: (Int) -> Unit,
) {
    if (pager.count < 2) return
    progressBarRangeInfo = ProgressBarRangeInfo(
        current = pager.index.toFloat(),
        range = 0f..(pager.count - 1).toFloat(),
        steps = pager.count - 2,
    )
    setProgress { wanted ->
        onSelect(wanted.roundToInt())
        true
    }
}

@Composable
private fun photoLabel(photos: List<Photo>, index: Int): String {
    if (photos.isEmpty()) return stringResource(R.string.place_no_photo)
    return photos.getOrNull(index)?.caption?.resolved() ?: stringResource(R.string.place_photo)
}

@Composable
private fun PlacePhotoThumbs(photos: List<Photo>, icon: JRIcons, selection: Int, onSelect: (Int) -> Unit) {
    val row = rememberLazyListState(initialFirstVisibleItemIndex = selection)
    var isPlaced by remember { mutableStateOf(false) }
    val isStill = reduceMotion()
    LaunchedEffect(selection) {
        row.centre(selection, isAnimated = isPlaced, isStill = isStill)
        isPlaced = true
    }
    LazyRow(
        state = row,
        contentPadding = PaddingValues(horizontal = Space.pt16),
        horizontalArrangement = Arrangement.spacedBy(Space.pt8),
    ) {
        itemsIndexed(photos, key = { _, photo -> photo.id }) { index, photo ->
            val position = stringResource(R.string.place_photo_position, index + 1, photos.size)
            PlacePhotoThumb(
                photo = photo,
                icon = icon,
                isSelected = index == selection,
                onSelect = { onSelect(index) },
                modifier = Modifier.testTag("place.photo.$index").semantics { contentDescription = position },
            )
        }
    }
}

private suspend fun LazyListState.centre(index: Int, isAnimated: Boolean, isStill: Boolean) {
    if (layoutInfo.visibleItemsInfo.none { it.index == index }) scrollToItem(index)
    val item = layoutInfo.visibleItemsInfo.firstOrNull { it.index == index } ?: return
    val middle = (layoutInfo.viewportStartOffset + layoutInfo.viewportEndOffset) / 2f
    val distance = item.offset + item.size / 2f - middle
    if (isAnimated) animateScrollBy(distance, Motion.respecting(isStill, Motion.snappy())) else scrollBy(distance)
}

private val thumbWidth = 82.dp
private val thumbHeight = 61.5.dp

@Composable
private fun PlacePhotoThumb(
    photo: Photo,
    icon: JRIcons,
    isSelected: Boolean,
    onSelect: () -> Unit,
    modifier: Modifier = Modifier,
) {
    PlainButton(onSelect, modifier.semantics { selected = isSelected }) {
        CachedPhoto(
            photo = photo,
            fallback = PhotoFallback(icon, Size.iconLG),
            modifier = Modifier
                .size(thumbWidth, thumbHeight)
                .selectionRing(isSelected)
                .clip(ContinuousShape(Radius.pt10)),
        )
    }
}
