package net.sakurabit.japanstationmap

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.job
import net.sakurabit.japanstationmap.core.data.StationStore
import net.sakurabit.japanstationmap.feature.places.CreditsScreenState
import net.sakurabit.japanstationmap.feature.places.PlaceScreenState
import net.sakurabit.japanstationmap.feature.station.LineScreenState
import net.sakurabit.japanstationmap.feature.station.StationScreenState
import net.sakurabit.japanstationmap.feature.station.StationSection

sealed interface ScreenState {
    class Station(val state: StationScreenState) : ScreenState

    class Place(val state: PlaceScreenState) : ScreenState

    class Line(val state: LineScreenState) : ScreenState

    class Credits(val state: CreditsScreenState) : ScreenState
}

class ScreenStates(private val store: StationStore?, private val scope: CoroutineScope) {
    private class Held(val state: ScreenState, val scope: CoroutineScope)

    private val held = mutableMapOf<Int, Held>()

    fun of(entry: StackEntry): ScreenState = held.getOrPut(entry.key) { hold(entry.route) }.state

    fun keep(entries: List<StackEntry>) {
        val gone = held.keys - entries.map { it.key }.toSet()
        for (key in gone) held.remove(key)?.scope?.cancel()
    }

    private fun hold(route: Route): Held {
        val own = CoroutineScope(scope.coroutineContext + Job(scope.coroutineContext.job))
        return Held(state(route, own), own)
    }

    private fun state(route: Route, own: CoroutineScope): ScreenState = when (route) {
        is Route.Station -> ScreenState.Station(StationScreenState(route.id, store, own))
        is Route.Nearby -> ScreenState.Station(StationScreenState(route.id, store, own, StationSection.Explore))
        is Route.Place -> ScreenState.Place(PlaceScreenState(route.id, store))
        is Route.Line -> ScreenState.Line(LineScreenState(route.id, store))
        Route.Credits -> ScreenState.Credits(CreditsScreenState(store))
    }
}
