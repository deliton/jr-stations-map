package net.sakurabit.japanstationmap.core.location

import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import kotlin.time.Duration.Companion.milliseconds
import kotlin.time.Duration.Companion.seconds

@OptIn(ExperimentalCoroutinesApi::class)
class LocationModelTest {
    private fun TestScope.model(source: FakeLocationSource) = LocationModel(source, backgroundScope)

    @Test
    fun askingWaitsForTheAnswerBeforeReadingThePosition() =
        runTest {
            val source = FakeLocationSource()
            val model = model(source)
            model.start()
            assertEquals(0, source.asks)
            model.request()
            assertEquals(1, source.asks)
            assertEquals(0, source.starts)
            source.onEvent?.invoke(LocationEvent.Access(LocationAccess.Allowed))
            assertEquals(1, source.starts)
            source.onEvent?.invoke(LocationEvent.Fix(LocationFixtures.nara))
            source.onEvent?.invoke(LocationEvent.Fix(LocationFixtures.nara))
            assertEquals(LocationFixtures.nara, model.fix)
            source.onEvent?.invoke(LocationEvent.Failure)
            assertEquals(1, model.failures)
            assertEquals(LocationFixtures.nara, model.fix)
            model.stop()
            assertEquals(1, source.stops)
        }

    @Test
    fun aPositionThatTakesTooLongCountsAsAFailure() =
        runTest {
            val source = FakeLocationSource()
            val model = model(source)
            model.request()
            advanceTimeBy(30.seconds)
            assertEquals(0, model.failures)
            source.onEvent?.invoke(LocationEvent.Access(LocationAccess.Allowed))
            advanceTimeBy(9.seconds)
            assertEquals(0, model.failures)
            advanceTimeBy(1001.milliseconds)
            assertEquals(1, model.failures)
            source.onEvent?.invoke(LocationEvent.Fix(LocationFixtures.nara))
            model.request()
            advanceTimeBy(30.seconds)
            assertEquals(1, model.failures)
        }

    @Test
    fun anAnswerInTimeIsNotAFailure() =
        runTest {
            val answers =
                listOf(LocationEvent.Fix(LocationFixtures.nara), LocationEvent.Access(LocationAccess.Denied))
            for (answer in answers) {
                val source = FakeLocationSource(LocationAccess.Allowed)
                val model = model(source)
                model.request()
                source.onEvent?.invoke(answer)
                advanceTimeBy(30.seconds)
                assertEquals(0, model.failures)
            }
        }

    @Test
    fun leavingTheMapStopsWaitingForThePosition() =
        runTest {
            val model = model(FakeLocationSource(LocationAccess.Allowed))
            model.start()
            model.stop()
            advanceTimeBy(30.seconds)
            assertEquals(0, model.failures)
        }

    @Test
    fun takingThePermissionBackForgetsThePosition() =
        runTest {
            val source = FakeLocationSource(LocationAccess.Allowed)
            val model = model(source)
            model.request()
            assertEquals(0, source.asks)
            source.onEvent?.invoke(LocationEvent.Fix(LocationFixtures.nara))
            source.onEvent?.invoke(LocationEvent.Access(LocationAccess.Denied))
            assertEquals(LocationAccess.Denied, model.access)
            assertNull(model.fix)
            assertEquals(1, source.starts)
        }

    @Test
    fun aStoppedModelDoesNotReadThePositionWhenAllowedLater() =
        runTest {
            val source = FakeLocationSource()
            val model = model(source)
            source.onEvent?.invoke(LocationEvent.Access(LocationAccess.Allowed))
            assertEquals(LocationAccess.Allowed, model.access)
            assertEquals(0, source.starts)
        }
}
