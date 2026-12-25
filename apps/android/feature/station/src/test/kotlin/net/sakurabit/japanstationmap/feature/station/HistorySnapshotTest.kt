package net.sakurabit.japanstationmap.feature.station

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.ui.test.junit4.v2.createComposeRule
import androidx.compose.ui.unit.dp
import net.sakurabit.japanstationmap.core.data.HistorySample
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.design.Space
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], qualifiers = Snapshots.TALL_WINDOW)
class HistorySnapshotTest {
    @get:Rule
    val compose = createComposeRule()

    private val page = HistoryPage.of(HistorySample.kyoto)
    private val header = HistoryHeader.of(HistorySample.story, StationSample.kyoto)

    @Test
    fun header() {
        Snapshots.savePair(compose, "History-Header", inset = 0.dp) {
            Column(verticalArrangement = Arrangement.spacedBy(Space.pt16)) {
                StationHistoryHeader(header, topInset = 0.dp)
                StationHistoryHeader(HistoryHeader.of(null, StationSample.kyoto), topInset = 0.dp)
            }
        }
    }

    @Test
    @Config(sdk = [36], qualifiers = Snapshots.TALL_WINDOW_IN_JAPANESE)
    fun headerInJapanese() {
        Snapshots.savePair(compose, "History-Header-in-Japanese", inset = 0.dp) {
            StationHistoryHeader(header, topInset = 0.dp)
        }
    }

    @Test
    fun kyoto() {
        Snapshots.savePair(compose, "History-Kyoto") {
            StationHistorySection(page, isAnimated = false, onNearby = {})
        }
    }

    @Test
    fun storyStillMissing() {
        Snapshots.savePair(compose, "History-Story-still-missing") {
            StationHistorySection(HistoryPage.of(HistorySample.plain), isAnimated = false, onNearby = null)
        }
    }

    @Test
    fun curiosityOpen() {
        Snapshots.savePair(compose, "History-Curiosity-open") {
            CuriosityCard(page.curiosities.first(), startsOpen = true)
        }
    }
}
