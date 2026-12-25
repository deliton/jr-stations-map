package net.sakurabit.japanstationmap.feature.places

import androidx.compose.foundation.ScrollState
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.delay
import net.sakurabit.japanstationmap.core.data.SearchQuery
import net.sakurabit.japanstationmap.core.data.SearchResults
import net.sakurabit.japanstationmap.core.data.StationStore
import kotlin.time.Duration
import kotlin.time.Duration.Companion.milliseconds

sealed interface SearchState {
    data object Idle : SearchState

    data class Searching(val query: String) : SearchState

    data class Found(val results: SearchResults) : SearchState

    data class Failed(val query: String) : SearchState
}

@Stable
class SearchModel(private val pause: Duration = 250.milliseconds) {
    var text by mutableStateOf("")
    var isEditing by mutableStateOf(false)
    var state: SearchState by mutableStateOf(SearchState.Idle)
        private set
    private var attempt by mutableIntStateOf(0)
    val scroll = ScrollState(initial = 0)

    val trigger: String get() = "$attempt $text"

    fun pick(recent: String) {
        text = recent
    }

    fun retry() {
        attempt += 1
    }

    suspend fun run(store: StationStore?) {
        val query = SearchQuery.trimmed(text)
        if (query.isEmpty() || store == null) {
            state = SearchState.Idle
            return
        }
        state = SearchState.Searching(query)
        delay(pause)
        state = found(query, store)
    }

    private suspend fun found(query: String, store: StationStore): SearchState = try {
        SearchState.Found(store.search(query))
    } catch (cancelled: CancellationException) {
        throw cancelled
    } catch (_: Exception) {
        SearchState.Failed(query)
    }
}
