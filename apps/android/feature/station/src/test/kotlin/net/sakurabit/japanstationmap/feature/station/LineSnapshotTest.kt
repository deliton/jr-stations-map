package net.sakurabit.japanstationmap.feature.station

import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.test.junit4.v2.createComposeRule
import net.sakurabit.japanstationmap.core.data.LineProfile
import net.sakurabit.japanstationmap.core.data.LineSample
import net.sakurabit.japanstationmap.core.design.JRTextScale
import net.sakurabit.japanstationmap.core.design.LocalFontScale
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], qualifiers = Snapshots.TALL_WINDOW)
class LineSnapshotTest {
    @get:Rule
    val compose = createComposeRule()

    private fun save(name: String, profile: LineProfile) {
        Snapshots.savePage(compose, name) {
            CompositionLocalProvider(LocalFontScale provides JRTextScale.MEDIUM) {
                LineShell(profile, LinePageLook(Snapshots.topInset, StationActions.none, isAnimated = false))
            }
        }
    }

    @Test
    fun naraLine() = save("Line-Nara-Line", LineSample.nara)

    @Test
    fun popularName() = save("Line-Popular-name", LineSample.kyoto)

    @Test
    fun officialLine() = save("Line-Official-line", LineSample.tokaido)

    @Test
    fun branch() = save("Line-Branch", LineSample.suigun)

    @Test
    @Config(sdk = [36], qualifiers = Snapshots.TALL_WINDOW_IN_JAPANESE)
    fun japanese() = save("Line-Japanese", LineSample.tokaido)
}
