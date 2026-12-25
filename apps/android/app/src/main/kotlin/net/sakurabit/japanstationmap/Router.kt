package net.sakurabit.japanstationmap

import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue

data class StackEntry(val key: Int, val route: Route, val isInstant: Boolean = false)

@Stable
class Router(start: Route? = null) {
    private var opened = 0
    var entries: List<StackEntry> by mutableStateOf(listOfNotNull(start?.let { entry(it) }))
        private set
    var isSearching by mutableStateOf(false)
        private set

    val path: List<Route> get() = entries.map { it.route }

    fun open(route: Route, isInstant: Boolean = false) {
        isSearching = false
        if (entries.lastOrNull()?.route == route) return
        entries = entries + entry(route, isInstant)
    }

    fun back() {
        entries = entries.dropLast(1)
    }

    fun home() {
        isSearching = false
        entries = emptyList()
    }

    fun search() {
        isSearching = true
    }

    fun closeSearch() {
        isSearching = false
    }

    private fun entry(route: Route, isInstant: Boolean = false): StackEntry {
        opened += 1
        return StackEntry(opened, route, isInstant)
    }
}
