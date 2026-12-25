package net.sakurabit.japanstationmap.feature.places

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import net.sakurabit.japanstationmap.core.data.PlaceSummary
import net.sakurabit.japanstationmap.core.design.FilterGroup
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRText
import net.sakurabit.japanstationmap.core.design.JRTextStyle
import net.sakurabit.japanstationmap.core.design.PlaceFilter
import net.sakurabit.japanstationmap.core.design.PlaceGrid
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.cardSurface

@Composable
fun ExploreSection(
    places: List<PlaceSummary>,
    onOpenPlace: (String) -> Unit,
    modifier: Modifier = Modifier,
    startsWith: PlaceFilter = PlaceFilter.All,
) {
    val catalog = remember(places) { ExploreCatalog.of(places) }
    var filter by rememberSaveable { mutableStateOf(startsWith) }
    Column(modifier.testTag("explore"), verticalArrangement = Arrangement.spacedBy(Space.pt16)) {
        if (catalog.places.isEmpty()) {
            ExploreEmpty()
        } else {
            val filters = catalog.filters
            if (filters.isNotEmpty()) FilterGroup(filter, { filter = it }, filters = filters)
            PlaceGrid(catalog.places(filter), onSelect = { onOpenPlace(it.id) })
        }
    }
}

@Composable
private fun ExploreEmpty() {
    JRText(
        text = stringResource(R.string.explore_empty),
        style = JRTextStyle.Body,
        color = JRColor.TextSecondary.color,
        modifier = Modifier.cardSurface().padding(Space.pt20).testTag("explore.empty"),
    )
}
