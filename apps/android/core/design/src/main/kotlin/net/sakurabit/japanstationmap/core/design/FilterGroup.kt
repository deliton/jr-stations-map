package net.sakurabit.japanstationmap.core.design

import androidx.annotation.StringRes
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import net.sakurabit.japanstationmap.core.data.PlaceCategory

enum class PlaceFilter(
    @param:StringRes val title: Int,
    val icon: JRIcons,
    private val categories: Set<PlaceCategory>,
) {
    All(R.string.design_filter_all, JRIcons.Grid, PlaceCategory.entries.toSet()),
    Temple(
        R.string.design_category_historic,
        JRIcons.ToriiAlt,
        setOf(
            PlaceCategory.Temple,
            PlaceCategory.Shrine,
            PlaceCategory.Castle,
            PlaceCategory.Garden,
            PlaceCategory.Historic,
        ),
    ),
    Leisure(
        R.string.design_category_leisure,
        JRIcons.Tree,
        setOf(PlaceCategory.Park, PlaceCategory.Nature, PlaceCategory.Onsen, PlaceCategory.Leisure),
    ),
    View(R.string.design_category_view, JRIcons.Eye, setOf(PlaceCategory.View)),
    Museum(R.string.design_category_museum, JRIcons.Museum, setOf(PlaceCategory.Museum)),
    Food(R.string.design_category_food, JRIcons.Food, setOf(PlaceCategory.Food, PlaceCategory.Roadside)),
    ;

    val identifier: String get() = name.lowercase()

    fun matches(category: PlaceCategory): Boolean = category in categories
}

@Composable
fun FilterGroup(
    selection: PlaceFilter,
    onSelect: (PlaceFilter) -> Unit,
    modifier: Modifier = Modifier,
    filters: List<PlaceFilter> = PlaceFilter.entries,
) {
    Row(
        modifier =
            modifier
                .fillMaxWidth()
                .background(JRColor.Surface.color, ContinuousShape(Radius.pt16))
                .padding(Space.pt4),
        horizontalArrangement = Arrangement.spacedBy(Space.pt4),
    ) {
        for (filter in filters) {
            FilterGroupButton(filter, filter == selection, { onSelect(filter) }, Modifier.weight(1f))
        }
    }
}

@Composable
private fun FilterGroupButton(
    filter: PlaceFilter,
    isSelected: Boolean,
    onClick: () -> Unit,
    modifier: Modifier,
) {
    val color = if (isSelected) JRColor.OnPrimary.color else JRColor.TextLabel.color
    val fill = if (isSelected) JRColor.PrimaryFill.color else Color.Transparent
    PlainButton(
        onClick = onClick,
        modifier = modifier.testTag("filter.${filter.identifier}").semantics { selected = isSelected },
        role = Role.Button,
    ) {
        Column(
            modifier = Modifier.height(Size.filter).background(fill, ContinuousShape(Radius.pt12)),
            verticalArrangement = Arrangement.spacedBy(Space.pt3, Alignment.CenterVertically),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            JRIcon(filter.icon, Size.icon, color)
            JRText(stringResource(filter.title), JRTextStyle.SmallLabel, color, fit = TextFit.oneLine)
        }
    }
}
