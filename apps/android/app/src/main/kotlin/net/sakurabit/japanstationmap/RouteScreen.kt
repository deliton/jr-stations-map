package net.sakurabit.japanstationmap

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import net.sakurabit.japanstationmap.core.design.RailLine
import net.sakurabit.japanstationmap.feature.places.CreditsScreen
import net.sakurabit.japanstationmap.feature.places.ExploreHeader
import net.sakurabit.japanstationmap.feature.places.ExploreHeaderFrame
import net.sakurabit.japanstationmap.feature.places.ExploreSection
import net.sakurabit.japanstationmap.feature.places.ExploreSurroundings
import net.sakurabit.japanstationmap.feature.places.ExploreTrack
import net.sakurabit.japanstationmap.feature.places.PlaceScreen
import net.sakurabit.japanstationmap.feature.station.LineScreen
import net.sakurabit.japanstationmap.feature.station.StationActions
import net.sakurabit.japanstationmap.feature.station.StationContent
import net.sakurabit.japanstationmap.feature.station.StationExplore
import net.sakurabit.japanstationmap.feature.station.StationScreen

val stationExplore = StationExplore(
    header = { slot ->
        val around = remember(slot.content) { surroundings(slot.content) }
        ExploreHeader(around, ExploreHeaderFrame(slot.topInset, slot.openMapWidth, slot.showsMap))
    },
    section = { places, onOpenPlace -> ExploreSection(places, onOpenPlace) }
)

fun surroundings(content: StationContent): ExploreSurroundings = ExploreSurroundings(
    station = content.detail,
    places = content.places,
    tracks = content.tracks.map { ExploreTrack(RailLine.of(it.line), it.points) }
)

fun stationActions(router: Router): StationActions = StationActions(
    onBack = router::back,
    onOpenStation = { router.open(Route.Station(it)) },
    onOpenLine = { router.open(Route.Line(it)) },
    onOpenPlace = { router.open(Route.Place(it)) }
)

@Composable
fun RouteScreen(screen: ScreenState, actions: StationActions) {
    when (screen) {
        is ScreenState.Station -> StationScreen(screen.state, stationExplore, actions)
        is ScreenState.Place -> PlaceScreen(screen.state, actions.onBack, actions.onOpenStation)
        is ScreenState.Line -> LineScreen(screen.state, actions)
        is ScreenState.Credits -> CreditsScreen(screen.state, actions.onBack)
    }
}
