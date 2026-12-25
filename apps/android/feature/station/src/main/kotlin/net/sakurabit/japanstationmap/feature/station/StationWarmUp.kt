package net.sakurabit.japanstationmap.feature.station

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.StationStore

object StationWarmUp {
    suspend fun sample(store: StationStore, near: Coordinate): StationContent? = runCatchingLoad {
        store.nearestStations(near, limit = 1).firstOrNull()?.let { StationContent.load(it.station.id, store) }
    }
}

@Composable
fun StationWarmUpPage(content: StationContent, modifier: Modifier = Modifier) {
    val scope = rememberCoroutineScope()
    val journey = remember(content) { StationJourney(content, scope) { null } }
    val slots = remember { StationSlots(StationExplore.none, StationActions.none, topInset = 0.dp) }
    Box(modifier.requiredSize(width = 393.dp, height = 852.dp).alpha(0f).clearAndSetSemantics {}) {
        StationOverview(StationWalk(journey, journey.pages.first()), slots, isAnimated = false)
    }
}
