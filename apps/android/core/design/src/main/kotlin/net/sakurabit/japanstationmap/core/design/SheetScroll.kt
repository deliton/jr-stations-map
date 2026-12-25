package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Dp

@Composable
fun SheetScroll(
    modifier: Modifier = Modifier,
    content: @Composable () -> Unit,
) {
    if (isAccessibilitySize()) {
        Column(modifier.verticalScroll(rememberScrollState())) { content() }
    } else {
        Column(modifier) { content() }
    }
}

@Composable
fun HeightLimit(
    limit: Dp,
    modifier: Modifier = Modifier,
    extra: () -> Float = { 0f },
    content: @Composable () -> Unit,
) {
    Layout(content, modifier) { measurables, constraints ->
        val lift = extra()
        val offered =
            if (constraints.hasBoundedHeight) maxOf(constraints.maxHeight - lift.toInt(), 0) else Constraints.Infinity
        val room = constraints.copy(minHeight = 0, maxHeight = minOf(offered, limit.roundToPx()))
        val placeables = measurables.map { it.measure(room) }
        layout(placeables.maxOfOrNull { it.width } ?: 0, placeables.maxOfOrNull { it.height } ?: 0) {
            placeables.forEach { it.place(0, 0) }
        }
    }
}
