package net.sakurabit.japanstationmap.core.design

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.input.TextFieldLineLimits
import androidx.compose.foundation.text.input.TextFieldState
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.foundation.text.input.setTextAndPlaceCursorAtEnd
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.unit.dp

@Composable
fun SearchBar(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    placeholder: String = stringResource(R.string.design_search_stations),
) {
    PlainButton(onClick, modifier.fillMaxWidth()) {
        Row(
            modifier =
                Modifier
                    .background(JRColor.Floating.color, ContinuousShape(Radius.pt16))
                    .heightIn(min = Size.buttonLarge)
                    .padding(horizontal = Space.pt16),
            horizontalArrangement = Arrangement.spacedBy(Space.pt10),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            JRIcon(JRIcons.Search, Size.icon, JRColor.OnFloating.color)
            JRText(
                text = placeholder,
                style = JRTextStyle.Placeholder,
                color = JRColor.OnFloatingSecondary.color,
                modifier = Modifier.weight(1f).padding(end = Space.pt10),
            )
        }
    }
}

data class SearchFieldState(
    val text: String,
    val isEditing: Boolean,
)

class SearchFieldActions(
    val onText: (String) -> Unit,
    val onEditing: (Boolean) -> Unit,
)

@Composable
fun SearchField(
    state: SearchFieldState,
    actions: SearchFieldActions,
    modifier: Modifier = Modifier,
    placeholder: String = stringResource(R.string.design_search_everything),
) {
    val shape = ContinuousShape(Radius.pt14)
    val border = if (state.isEditing) JRColor.Accent.color else JRColor.SurfaceSunken.color
    Row(
        modifier =
            modifier
                .background(JRColor.BgPage.color, shape)
                .innerBorder(if (state.isEditing) 2.dp else 1.dp, border, shape)
                .heightIn(min = Size.searchField)
                .padding(start = Space.pt14, end = Space.pt8),
        horizontalArrangement = Arrangement.spacedBy(Space.pt10),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        JRIcon(JRIcons.Search, Size.icon, JRColor.Ink.color)
        SearchInput(state, actions, placeholder, Modifier.weight(1f))
        if (state.text.isNotEmpty()) ClearButton { actions.onText("") }
    }
}

@Composable
private fun SearchInput(
    state: SearchFieldState,
    actions: SearchFieldActions,
    placeholder: String,
    modifier: Modifier,
) {
    var isFocused by remember { mutableStateOf(false) }
    val focus = rememberFieldFocus(state.isEditing, isFocused)
    BasicTextField(
        state = rememberFieldText(state.text, actions.onText),
        modifier =
            modifier
                .testTag("search.field")
                .semantics { contentDescription = placeholder }
                .focusRequester(focus)
                .onFocusChanged {
                    if (it.isFocused != isFocused) {
                        isFocused = it.isFocused
                        actions.onEditing(it.isFocused)
                    }
                },
        textStyle = JRTextStyle.Input.textStyle(JRColor.Ink.color),
        keyboardOptions = KeyboardOptions(autoCorrectEnabled = false, imeAction = ImeAction.Search),
        lineLimits = TextFieldLineLimits.SingleLine,
        cursorBrush = SolidColor(JRColor.Accent.color),
        decorator = { field ->
            Box(contentAlignment = Alignment.CenterStart) {
                if (state.text.isEmpty()) {
                    JRText(placeholder, JRTextStyle.Input, JRColor.TextSecondary.color, fit = TextFit.oneLine)
                }
                field()
            }
        },
    )
}

@Composable
private fun rememberFieldText(
    text: String,
    onText: (String) -> Unit,
): TextFieldState {
    val field = rememberTextFieldState(text)
    val send by rememberUpdatedState(onText)
    var sent by remember { mutableStateOf(text) }
    LaunchedEffect(text) {
        if (text != sent) {
            sent = text
            field.setTextAndPlaceCursorAtEnd(text)
        }
    }
    LaunchedEffect(field) {
        snapshotFlow { field.text.toString() }.collect {
            if (it != sent) {
                sent = it
                send(it)
            }
        }
    }
    return field
}

@Composable
private fun rememberFieldFocus(
    isEditing: Boolean,
    isFocused: Boolean,
): FocusRequester {
    val focus = remember { FocusRequester() }
    val manager = LocalFocusManager.current
    var last by remember { mutableStateOf(isEditing) }
    LaunchedEffect(isEditing) {
        if (isEditing != last && isEditing != isFocused) {
            if (isEditing) focus.requestFocus() else manager.clearFocus()
        }
        last = isEditing
    }
    return focus
}

@Composable
private fun ClearButton(onClick: () -> Unit) {
    val label = stringResource(R.string.design_clear_search)
    PlainButton(onClick, Modifier.semantics { contentDescription = label }) {
        IconTile(
            look = IconTileLook(JRIcons.Close, Size.iconXS, JRColor.Ink.color, JRColor.ControlSubtle.color),
            size = 32.dp,
            shape = CircleShape,
        )
    }
}

@Composable
fun SearchHeader(
    state: SearchFieldState,
    actions: SearchFieldActions,
    onBack: () -> Unit,
    modifier: Modifier = Modifier,
) {
    Row(
        modifier =
            modifier
                .fillMaxWidth()
                .background(JRColor.Surface.color)
                .bottomDivider(JRColor.SurfaceSunken.color)
                .padding(start = Space.pt16, top = Space.pt16, end = Space.pt16, bottom = Space.pt10),
        horizontalArrangement = Arrangement.spacedBy(Space.pt8),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        JRIconButton(JRIcons.Back, stringResource(R.string.design_back), JRIconButtonKind.plain, onBack)
        SearchField(state, actions, Modifier.weight(1f))
    }
}
