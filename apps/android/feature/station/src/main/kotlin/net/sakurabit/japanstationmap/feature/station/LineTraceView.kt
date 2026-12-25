package net.sakurabit.japanstationmap.feature.station

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Spacer
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawWithCache
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Density
import net.sakurabit.japanstationmap.core.data.LineProfile
import net.sakurabit.japanstationmap.core.data.TraceArea
import net.sakurabit.japanstationmap.core.data.TraceFrame
import net.sakurabit.japanstationmap.core.design.ContinuousShape
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.JRTheme
import net.sakurabit.japanstationmap.core.design.LocalIsJapanese
import net.sakurabit.japanstationmap.core.design.Radius
import kotlin.math.roundToInt

private const val LARGEST_TEXT = 1.15f
private const val NETWORK_OPACITY = 0.13f

@Composable
fun LineTraceView(profile: LineProfile, area: TraceArea, modifier: Modifier = Modifier) {
    val density = LocalDensity.current
    val label = stringResource(R.string.line_trace, profile.line.name.resolved(LocalIsJapanese.current))
    val capped = Density(density.density, density.fontScale.coerceAtMost(LARGEST_TEXT))
    CompositionLocalProvider(LocalDensity provides capped) {
        val drawing = rememberTraceDrawing(profile)
        Spacer(
            modifier
                .testTag("line.trace")
                .semantics { contentDescription = label }
                .traceHeight(area)
                .clip(ContinuousShape(Radius.pt18))
                .background(JRTheme.colors.mapBg)
                .drawWithCache {
                    val frame = TraceFrame(area, (size.width / density.density).toDouble())
                    val picture = drawing.picture(TraceSketch.of(profile.trace, frame), frame.size)
                    onDrawBehind { picture.draw(this) }
                },
        )
    }
}

@Composable
private fun rememberTraceDrawing(profile: LineProfile): TraceDrawing {
    val palette = JRTheme.colors
    val colors = TraceColors(
        line = LineMapColor.line(profile.line.colorHex).color,
        bead = LineMapColor.bead(profile.line.colorHex).color,
        ground = palette.mapBg,
        network = palette.mapLabel.copy(alpha = NETWORK_OPACITY),
        label = palette.onDark,
    )
    val text = TraceText(
        measurer = rememberTextMeasurer(),
        density = LocalDensity.current,
        isJapanese = LocalIsJapanese.current,
        main = JRTextStyle.mapStation.textStyle(),
        branch = JRTextStyle.smallLabel.textStyle(),
    )
    return remember(colors, text) { TraceDrawing(colors, text) }
}

private fun Modifier.traceHeight(area: TraceArea): Modifier = layout { measurable, constraints ->
    val frame = TraceFrame(area, (constraints.maxWidth / density).toDouble())
    val height = (frame.size.height * density).roundToInt()
    val placeable = measurable.measure(Constraints.fixed(constraints.maxWidth, height))
    layout(placeable.width, placeable.height) { placeable.place(0, 0) }
}
