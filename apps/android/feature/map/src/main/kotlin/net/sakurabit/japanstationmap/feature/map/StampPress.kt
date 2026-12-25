package net.sakurabit.japanstationmap.feature.map

import android.graphics.Bitmap
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.graphics.asAndroidBitmap
import androidx.compose.ui.graphics.rememberGraphicsLayer
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.CompletableDeferred

class StampSheet {
    var wanted by mutableStateOf(emptySet<Stamp>())
        private set
    var pressed by mutableStateOf(emptyMap<Stamp, Bitmap>())
        private set
    private var ink: Any? = null

    val missing: Set<Stamp> get() = wanted - pressed.keys

    fun want(stamps: Set<Stamp>, ink: Any?) {
        if (ink != this.ink) {
            this.ink = ink
            pressed = emptyMap()
        }
        wanted = stamps
        if (pressed.size > MOST) pressed = pressed.filterKeys(stamps::contains)
    }

    fun press(stamp: Stamp, picture: Bitmap) {
        pressed = pressed + (stamp to picture)
    }

    private companion object {
        const val MOST = 60
    }
}

@Composable
fun StampPress(sheet: StampSheet, modifier: Modifier = Modifier) {
    Box(modifier.size(0.dp).clearAndSetSemantics {}) {
        for (stamp in sheet.missing) {
            key(stamp) { Impression(stamp) { sheet.press(stamp, it) } }
        }
    }
}

@Composable
private fun Impression(stamp: Stamp, onPress: (Bitmap) -> Unit) {
    val layer = rememberGraphicsLayer()
    val inked = remember(stamp) { CompletableDeferred<Unit>() }
    val press by rememberUpdatedState(onPress)
    Box(
        Modifier
            .requiredSize(stamp.size.width.dp, stamp.size.height.dp)
            .drawWithContent {
                layer.record { this@drawWithContent.drawContent() }
                inked.complete(Unit)
            }
    ) {
        stamp.Draw()
    }
    LaunchedEffect(stamp) {
        inked.await()
        withFrameNanos {}
        val picture = layer.toImageBitmap().asAndroidBitmap()
        press(picture.copy(Bitmap.Config.ARGB_8888, false))
    }
}
