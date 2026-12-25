package net.sakurabit.japanstationmap.feature.places

import java.io.File
import kotlin.time.Duration
import kotlin.time.Duration.Companion.seconds
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.yield
import net.sakurabit.japanstationmap.core.data.FailingStore
import net.sakurabit.japanstationmap.core.data.StationLibrary
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test

class SearchModelTest {
    private val library = StationLibrary(File(checkNotNull(System.getProperty("jr.database"))))

    private fun model(text: String, pause: Duration = Duration.ZERO) = SearchModel(pause).also { it.text = text }

    @Test
    fun emptyTextIsIdle() = runTest {
        val model = model("  ")
        model.run(library)
        assertEquals(SearchState.Idle, model.state)
    }

    @Test
    fun withoutDataTheSearchStaysIdle() = runTest {
        val model = model("kyoto")
        model.run(null)
        assertEquals(SearchState.Idle, model.state)
    }

    @Test
    fun textFindsResults() = runTest {
        val model = model(" kyoto ")
        model.run(library)
        val results = (model.state as SearchState.Found).results
        assertEquals("kyoto", results.query)
        assertEquals("Q801046", results.stations.first().id)
    }

    @Test
    fun aBrokenStoreFailsAndCanRetry() = runTest {
        val model = model("kyoto")
        val before = model.trigger
        model.run(FailingStore())
        assertEquals(SearchState.Failed("kyoto"), model.state)
        model.retry()
        assertNotEquals(before, model.trigger)
    }

    @Test
    fun aCancelledSearchKeepsWaiting() = runTest {
        val model = model("kyoto", pause = 30.seconds)
        val search = launch { model.run(library) }
        yield()
        search.cancel()
        search.join()
        assertEquals(SearchState.Searching("kyoto"), model.state)
    }
}
