package net.sakurabit.japanstationmap.core.design

import android.graphics.BitmapFactory
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.ContentTransform
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.unit.Dp
import kotlin.coroutines.cancellation.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.withContext
import net.sakurabit.japanstationmap.core.data.Photo
import net.sakurabit.japanstationmap.core.data.PhotoRetry
import net.sakurabit.japanstationmap.core.data.PhotoStore

val LocalPhotoStore = staticCompositionLocalOf<PhotoStore?> { null }

val LocalPhotoRetry = staticCompositionLocalOf<PhotoRetry?> { null }

val LocalLoadedPhotos = staticCompositionLocalOf<Map<String, ImageBitmap>> { emptyMap() }

data class PhotoFallback(val icon: JRIcons, val size: Dp)

private sealed interface PhotoState {
    data object Waiting : PhotoState

    data object Failed : PhotoState

    data class Shown(val image: ImageBitmap) : PhotoState
}

private class PhotoLoader {
    var state by mutableStateOf<PhotoState>(PhotoState.Waiting)
        private set
    private var shown: String? = null

    suspend fun load(url: String?, store: PhotoStore?) {
        if (url == null || store == null || url == shown) return
        val image = picture(url, store)
        shown = if (image == null) null else url
        state = if (image == null) PhotoState.Failed else PhotoState.Shown(image)
    }

    private suspend fun picture(url: String, store: PhotoStore): ImageBitmap? = try {
        val data = store.data(url)
        withContext(Dispatchers.Default) { BitmapFactory.decodeByteArray(data, 0, data.size)?.asImageBitmap() }
    } catch (cancelled: CancellationException) {
        throw cancelled
    } catch (_: Exception) {
        null
    }
}

private val firstRound = MutableStateFlow(0)

@Composable
fun CachedPhoto(photo: Photo?, fallback: PhotoFallback, modifier: Modifier = Modifier) {
    val store = LocalPhotoStore.current
    val loader = remember { PhotoLoader() }
    val round by (LocalPhotoRetry.current?.round ?: firstRound).collectAsState()
    LaunchedEffect(photo?.url, round, store) { loader.load(photo?.url, store) }
    val ready = photo?.let { LocalLoadedPhotos.current[it.url] }
    val state = if (ready != null && loader.state !is PhotoState.Shown) PhotoState.Shown(ready) else loader.state
    Box(modifier.clipToBounds().testTag("photo")) {
        PhotoPlaceholder(Modifier.fillMaxSize())
        AnimatedContent(
            targetState = state,
            modifier = Modifier.fillMaxSize(),
            transitionSpec = { ContentTransform(fadeIn(Motion.fade()), fadeOut(Motion.fade())) },
            label = "photo"
        ) { shown -> PhotoLayer(shown, fallback) }
    }
}

@Composable
private fun PhotoLayer(state: PhotoState, fallback: PhotoFallback) {
    when (state) {
        is PhotoState.Waiting -> Box(Modifier.fillMaxSize())

        is PhotoState.Failed -> EmptyPhoto(fallback.icon, fallback.size, Modifier.fillMaxSize())

        is PhotoState.Shown ->
            Image(
                bitmap = state.image,
                contentDescription = null,
                modifier = Modifier.fillMaxSize(),
                contentScale = ContentScale.Crop
            )
    }
}

@Composable
fun PhotoPages(
    photos: List<Photo>,
    selection: Int,
    onSelect: (Int) -> Unit,
    icon: JRIcons,
    modifier: Modifier = Modifier
) {
    val fallback = PhotoFallback(icon, Size.emptyPhotoIcon)
    if (photos.size <= 1) {
        CachedPhoto(photos.firstOrNull(), fallback, modifier)
        return
    }
    val latestSelection by rememberUpdatedState(selection)
    val latestOnSelect by rememberUpdatedState(onSelect)
    val pager = rememberPagerState(initialPage = selection) { photos.size }
    LaunchedEffect(selection) {
        if (selection != pager.currentPage) pager.animateScrollToPage(selection)
    }
    LaunchedEffect(pager.settledPage) {
        if (pager.settledPage != latestSelection) latestOnSelect(pager.settledPage)
    }
    HorizontalPager(pager, modifier) { index ->
        val label = stringResource(R.string.design_photo_position, index + 1, photos.size)
        CachedPhoto(
            photo = photos[index],
            fallback = fallback,
            modifier =
                Modifier.fillMaxSize().clearAndSetSemantics {
                    contentDescription = label
                    role = Role.Image
                }
        )
    }
}
