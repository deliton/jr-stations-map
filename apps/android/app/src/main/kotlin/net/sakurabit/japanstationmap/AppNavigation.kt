package net.sakurabit.japanstationmap

import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.clearAndSetSemantics
import net.sakurabit.japanstationmap.core.data.StationLanguage
import net.sakurabit.japanstationmap.core.design.Motion
import net.sakurabit.japanstationmap.core.design.isJapanese
import net.sakurabit.japanstationmap.feature.map.HomeActions
import net.sakurabit.japanstationmap.feature.map.HomeScreen
import net.sakurabit.japanstationmap.feature.map.MapRoute
import net.sakurabit.japanstationmap.feature.map.MapScene
import net.sakurabit.japanstationmap.feature.map.MapStores
import net.sakurabit.japanstationmap.feature.places.SearchExits
import net.sakurabit.japanstationmap.feature.places.SearchModel
import net.sakurabit.japanstationmap.feature.places.SearchScreen
import net.sakurabit.japanstationmap.feature.places.SearchSources

@Composable
fun AppNavigation(model: AppModel, modifier: Modifier = Modifier) {
    val router = model.router
    val scope = rememberCoroutineScope()
    val states = remember(model.stores) { ScreenStates(model.stores?.stations, scope) }
    val actions = remember(router) { stationActions(router) }
    val scene = rememberScene(model)
    LaunchedEffect(router.entries) { states.keep(router.entries) }
    Box(modifier.fillMaxSize()) {
        ScreenStack(
            router = router,
            home = { isCovered -> HomeScreen(scene, homeActions(router), isCovered = isCovered) },
            screen = { entry -> RouteScreen(remember(states) { states.of(entry) }, actions) },
            modifier = if (router.isSearching) Modifier.clearAndSetSemantics {} else Modifier
        )
        SearchCover(model)
    }
}

@Composable
private fun rememberScene(model: AppModel): MapScene {
    val language = if (isJapanese()) StationLanguage.Japanese else StationLanguage.English
    return remember(model.stores, language) {
        MapScene(MapStores(model.stores?.map, model.stores?.stations), language, model.services.location)
    }
}

private fun homeActions(router: Router): HomeActions = HomeActions(
    onOpen = { router.open(route(it), isInstant = it is MapRoute.Station && it.isPulled) },
    onSearch = router::search,
    onCredits = { router.open(Route.Credits) }
)

fun route(route: MapRoute): Route = when (route) {
    is MapRoute.Station -> Route.Station(route.id)
    is MapRoute.Nearby -> Route.Nearby(route.id)
    is MapRoute.Place -> Route.Place(route.id)
}

@Composable
private fun SearchCover(model: AppModel) {
    val router = model.router
    BackHandler(enabled = router.isSearching, onBack = router::closeSearch)
    AnimatedVisibility(
        visible = router.isSearching,
        enter = slideInVertically(Motion.follow()) { it },
        exit = slideOutVertically(Motion.follow()) { it }
    ) {
        val sources = SearchSources(model.stores?.stations, model.services.recents) { model.services.location.fix }
        SearchScreen(
            model = remember { SearchModel() },
            sources = sources,
            exits = SearchExits(onOpen = { Route.of(it)?.let(router::open) }, onClose = router::closeSearch),
            modifier = Modifier.pointerInput(Unit) {}
        )
    }
}
