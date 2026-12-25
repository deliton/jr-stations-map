package net.sakurabit.japanstationmap.feature.station

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Modifier
import androidx.compose.ui.test.junit4.v2.createComposeRule
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.design.JRColor
import net.sakurabit.japanstationmap.core.design.JRTextScale
import net.sakurabit.japanstationmap.core.design.LocalFontScale
import net.sakurabit.japanstationmap.core.design.PreviewGround
import net.sakurabit.japanstationmap.core.design.Shimmering
import net.sakurabit.japanstationmap.core.design.Space
import net.sakurabit.japanstationmap.core.design.StationSkeletonPage
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], qualifiers = Snapshots.TALL_WINDOW)
class StationSnapshotTest {
    @get:Rule
    val compose = createComposeRule()

    private fun savePage(name: String, section: StationSection, fontScale: Float = JRTextScale.MEDIUM) {
        Snapshots.savePage(compose, name) {
            val scope = rememberCoroutineScope()
            val journey = remember { StationJourney(StationPreview.content, scope, section) { null } }
            CompositionLocalProvider(LocalFontScale provides fontScale) {
                StationOverview(
                    walk = StationWalk(journey, journey.pages.first()),
                    slots = StationSlots(StationExplore.none, StationActions.none, Snapshots.topInset),
                    isAnimated = false
                )
            }
        }
    }

    @Test
    fun overview() = savePage("Station-Overview", StationSection.Overview)

    @Test
    fun history() = savePage("Station-History", StationSection.History)

    @Test
    fun largeText() = savePage("Large-text-Station", StationSection.Overview, fontScale = JRTextScale.ACCESSIBILITY_3)

    @Test
    fun loading() {
        Snapshots.savePage(compose, "Station-Loading") {
            Box(Modifier.fillMaxSize().background(JRColor.BgPage.color)) {
                Shimmering(isAnimated = false) { StationSkeletonPage() }
            }
        }
    }

    @Test
    fun openMap() {
        Snapshots.savePair(compose, "Station-Open-map", ground = PreviewGround.Ink) {
            Row(horizontalArrangement = Arrangement.spacedBy(Space.pt16)) {
                OpenMapButton(StationSample.kyotoSummary, isOnDark = false)
                OpenMapButton(StationSample.kyotoSummary, isOnDark = true)
            }
        }
    }

    @Test
    fun linesFromHere() {
        Snapshots.savePair(compose, "Station-Lines-from-here") {
            val scope = rememberCoroutineScope()
            StationLinesSection(
                state = remember { StationPageState(StationPreview.lines, openLines = setOf("jr-kyoto")) },
                otherLines = StationFacts.otherLines(StationSample.kyoto.otherLines),
                actions = remember { StationLineActions(scope, PagePin(), {}, { false }, {}) }
            )
        }
    }

    @Test
    fun didYouKnow() {
        Snapshots.savePair(compose, "Station-Did-you-know") { TownFactCard(checkNotNull(StationPreview.content.fact)) }
    }
}
