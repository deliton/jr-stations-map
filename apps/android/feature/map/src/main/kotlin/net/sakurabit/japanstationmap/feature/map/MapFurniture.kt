package net.sakurabit.japanstationmap.feature.map

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import java.text.NumberFormat
import kotlin.math.abs
import kotlinx.coroutines.delay
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRShadow
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.PlainButton
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.TextFit
import net.sakurabit.japanstationmap.core.design.isDarkMode
import net.sakurabit.japanstationmap.core.design.jrShadow

object MapInk {
    val light = Color(0xFF6B6B70)
    val dark = Color(0xFFAEAEB2)
    const val CREDIT_GROUND = 0.85f
    const val STILL_MILLIS = 1200L
    const val COPYRIGHT = "https://www.openstreetmap.org/copyright"

    val color: Color
        @Composable get() = if (isDarkMode()) dark else light

    fun distance(meters: Double): Pair<Double, String> = if (meters >= 1000) meters / 1000 to "km" else meters to "m"
}

@Composable
fun MapScaleBar(ruler: MapRuler, modifier: Modifier = Modifier) {
    LaunchedEffect(ruler.changes) {
        delay(MapInk.STILL_MILLIS)
        ruler.hide()
    }
    var last by remember { mutableStateOf(RulerMark(0.0, 0.0)) }
    ruler.mark?.let { last = it }
    AnimatedVisibility(ruler.mark != null, modifier.clearAndSetSemantics {}, enter = fadeIn(), exit = fadeOut()) {
        RulerBar(last)
    }
}

@Composable
fun RulerBar(mark: RulerMark, modifier: Modifier = Modifier) {
    val (size, unit) = MapInk.distance(mark.meters)
    val number = NumberFormat.getNumberInstance()
    val color = MapInk.color
    Column(modifier.width(mark.length.dp + 32.dp), verticalArrangement = Arrangement.spacedBy(Space.pt2)) {
        Row(Modifier.width(mark.length.dp), horizontalArrangement = Arrangement.SpaceBetween) {
            JRText("0", JRTextStyle.Badge, color, fit = TextFit.fixed)
            JRText("${number.format(size)} $unit", JRTextStyle.Badge, color, fit = TextFit.fixed)
        }
        Row(Modifier.width(mark.length.dp).height(4.dp)) {
            Box(Modifier.weight(1f).height(4.dp).background(color))
            Box(Modifier.weight(1f).height(4.dp).background(color.copy(alpha = 0.35f)))
        }
    }
}

@Composable
fun MapCompass(heading: Double, onClick: () -> Unit, modifier: Modifier = Modifier) {
    val label = stringResource(R.string.map_reset_north)
    AnimatedVisibility(abs(heading) > 0.5 && abs(heading) < 359.5, modifier, enter = fadeIn(), exit = fadeOut()) {
        PlainButton(onClick, Modifier.testTag("map.compass").semantics { contentDescription = label }) {
            Box(
                Modifier
                    .size(44.dp)
                    .jrShadow(JRShadow.pin, CircleShape)
                    .background(JRColor.Floating.color, CircleShape)
                    .rotate(-heading.toFloat()),
                contentAlignment = Alignment.Center
            ) {
                CompassNeedle(Modifier.align(Alignment.TopCenter).padding(top = Space.pt4).size(8.dp, 6.dp))
                JRText(stringResource(R.string.map_north), JRTextStyle.SmallLabel, JRColor.OnFloating.color)
            }
        }
    }
}

@Composable
private fun CompassNeedle(modifier: Modifier = Modifier) {
    val red = JRColor.History.color
    Canvas(modifier) {
        val needle =
            Path().apply {
                moveTo(size.width / 2, 0f)
                lineTo(size.width, size.height)
                lineTo(0f, size.height)
                close()
            }
        drawPath(needle, red)
    }
}

@Composable
fun MapCredit(modifier: Modifier = Modifier) {
    val links = LocalUriHandler.current
    PlainButton(onClick = { links.openUri(MapInk.COPYRIGHT) }, modifier = modifier.testTag("map.credit")) {
        JRText(
            text = stringResource(R.string.map_credits),
            style = JRTextStyle.SmallLabel,
            color = MapInk.color,
            modifier =
                Modifier
                    .padding(horizontal = Space.pt12, vertical = Space.pt6)
                    .background(JRColor.Surface.color.copy(alpha = MapInk.CREDIT_GROUND), CircleShape)
                    .padding(horizontal = Space.pt8, vertical = Space.pt2),
            fit = TextFit.oneLine
        )
    }
}
