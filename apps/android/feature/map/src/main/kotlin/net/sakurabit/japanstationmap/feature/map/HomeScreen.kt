package net.sakurabit.japanstationmap.feature.map

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import net.sakurabit.japanstationmap.core.design.JRButton
import net.sakurabit.japanstationmap.core.design.JRButtonKind
import net.sakurabit.japanstationmap.core.design.SearchBar
import net.sakurabit.japanstationmap.core.design.Space

class HomeActions(val onOpen: (MapRoute) -> Unit, val onSearch: () -> Unit, val onCredits: () -> Unit)

@Composable
fun HomeScreen(scene: MapScene, actions: HomeActions, modifier: Modifier = Modifier, isCovered: Boolean = false) {
    val context = LocalContext.current
    if (remember(context) { MapSupport.isThere(context) }) {
        MapHomeView(scene, actions.onOpen, modifier, isCovered) { HomeBar(actions) }
    } else {
        NoMapHome(scene, actions, modifier, isCovered)
    }
}

@Composable
fun HomeBar(actions: HomeActions, modifier: Modifier = Modifier) {
    Row(
        modifier = modifier.fillMaxWidth().padding(start = Space.pt16, top = Space.pt8, end = Space.pt16),
        horizontalArrangement = Arrangement.spacedBy(Space.pt8),
        verticalAlignment = Alignment.CenterVertically
    ) {
        SearchBar(actions.onSearch, Modifier.weight(1f).testTag("home.search"))
        JRButton(
            title = stringResource(R.string.map_about),
            onClick = actions.onCredits,
            modifier = Modifier.testTag("home.credits"),
            kind = JRButtonKind.small
        )
    }
}
