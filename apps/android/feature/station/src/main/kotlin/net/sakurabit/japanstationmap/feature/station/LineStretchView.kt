package net.sakurabit.japanstationmap.feature.station

import android.content.Context
import android.view.accessibility.AccessibilityManager
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInRoot
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRIcon
import net.sakurabit.japanstationmap.core.design.JRIcons
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.Motion
import net.sakurabit.japanstationmap.core.design.Size
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.reduceMotion

private const val DISABLED_OPACITY = 0.4f

@Composable
internal fun LineStretchView(line: StationLineItem, state: StationPageState, actions: StationLineActions) {
    val reduceMotion = reduceMotion()
    val traveler = remember(line.id, state, actions, reduceMotion) {
        StretchTraveler(line.id, state, actions, reduceMotion)
    }
    val density = LocalDensity.current.density
    val stretch = line.stretch
    val landing = rememberLanding(line.id, traveler, actions)
    Column(
        modifier = Modifier.onGloballyPositioned { actions.pin.tops[line.id] = it.top(density) },
        verticalArrangement = Arrangement.spacedBy(Space.pt10),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(Space.pt4)) {
            StepButton(StretchStep.Previous, line.id, isEnabled = !stretch.atStart, onClick = traveler::back)
            StretchStrip(
                look = StretchLook(stretch, line.color, landing),
                motion = traveler.motion,
                onOpen = traveler::open,
                modifier = Modifier.weight(1f)
            )
            StepButton(StretchStep.Next, line.id, isEnabled = !stretch.atEnd, onClick = traveler::forward)
        }
        JRText(
            text = stringResource(R.string.station_stretch_position, stretch.position, stretch.stops.size),
            style = JRTextStyle.Label,
            color = JRColor.TextSecondary.color,
            modifier = Modifier.testTag("station.line.${line.id}.position")
        )
    }
}

private fun LayoutCoordinates.top(density: Float): Double = positionInRoot().y / density.toDouble()

@Composable
private fun rememberLanding(id: String, traveler: StretchTraveler, actions: StationLineActions): FocusRequester {
    val focus = remember { FocusRequester() }
    val context = LocalContext.current
    val isFront = actions.isFrontPage()
    LaunchedEffect(isFront, traveler) {
        if (!isFront) return@LaunchedEffect
        if (actions.pin.claimLanding(id) && context.isExploredByTouch()) focus.requestFocus()
        traveler.land()
    }
    return focus
}

private fun Context.isExploredByTouch(): Boolean =
    getSystemService(AccessibilityManager::class.java).isTouchExplorationEnabled

private enum class StretchStep(val icon: JRIcons, val label: Int, val tag: String) {
    Previous(JRIcons.Back, R.string.station_previous_stop, "previous"),
    Next(JRIcons.ChevronRight, R.string.station_next_stop, "next")
}

@Composable
private fun StepButton(step: StretchStep, lineId: String, isEnabled: Boolean, onClick: () -> Unit) {
    val label = stringResource(step.label)
    val interaction = remember { MutableInteractionSource() }
    val isPressed by interaction.collectIsPressedAsState()
    val opacity = if (isPressed) Motion.PRESSED_OPACITY else 1f
    Box(
        modifier = Modifier
            .testTag("station.line.$lineId.${step.tag}")
            .semantics { contentDescription = label }
            .size(Size.hit)
            .alpha(if (isEnabled) opacity else DISABLED_OPACITY)
            .background(JRColor.SurfaceSunken.color, CircleShape)
            .clickable(interaction, indication = null, isEnabled, role = Role.Button, onClick = onClick),
        contentAlignment = Alignment.Center
    ) {
        JRIcon(step.icon, Size.iconMD, JRColor.Ink.color)
    }
}
