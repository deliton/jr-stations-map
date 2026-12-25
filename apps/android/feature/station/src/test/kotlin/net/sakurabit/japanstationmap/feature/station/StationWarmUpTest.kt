package net.sakurabit.japanstationmap.feature.station

import androidx.compose.runtime.getValue
import androidx.compose.runtime.setValue
import androidx.compose.ui.test.junit4.v2.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import kotlinx.coroutines.test.runTest
import net.sakurabit.japanstationmap.core.data.FailingStore
import net.sakurabit.japanstationmap.core.data.StationSample
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], qualifiers = "w375dp-h812dp-xxhdpi")
class StationWarmUpTest {
    @get:Rule
    val compose = createComposeRule()

    private val place = StationSample.kyotoSummary.coordinate

    @Test
    fun theSampleIsTheNearestStation() = runTest {
        val content = StationWarmUp.sample(FakeStationStore(), place)
        assertEquals(StationSample.kyotoSummary.id, content?.detail?.id)
    }

    @Test
    fun aBrokenStoreWarmsNothing() = runTest {
        assertNull(StationWarmUp.sample(FailingStore(), place))
    }

    @Test
    fun theWarmPageLaysOutButSaysNothing() {
        compose.setContent { StationWarmUpPage(StationPreview.content) }
        compose.waitForIdle()
        compose.onNodeWithTag("station.stats").assertDoesNotExist()
    }
}
