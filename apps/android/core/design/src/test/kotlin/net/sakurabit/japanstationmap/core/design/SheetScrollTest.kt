package net.sakurabit.japanstationmap.core.design

import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.assertHeightIsEqualTo
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsNotDisplayed
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipeUp
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config

@RunWith(AndroidJUnit4::class)
@Config(sdk = [36], qualifiers = "en-rUS-w375dp-h812dp-480dpi")
class SheetScrollTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    @Composable
    private fun Limited(content: Dp, extra: () -> Float = { 0f }) {
        HeightLimit(limit = 200.dp, modifier = Modifier.testTag("limit"), extra = extra) {
            Box(Modifier.size(100.dp, content))
        }
    }

    @Test
    fun contentTallerThanTheLimitIsCutToIt() {
        rule.setContent { Limited(content = 500.dp) }
        rule.onNodeWithTag("limit").assertHeightIsEqualTo(200.dp)
    }

    @Test
    fun shortContentKeepsItsOwnHeight() {
        rule.setContent { Box(Modifier.height(150.dp)) { Limited(content = 40.dp) } }
        rule.onNodeWithTag("limit").assertHeightIsEqualTo(40.dp)
    }

    @Test
    fun theLimitHoldsInsideAPageThatScrolls() {
        rule.setContent { Column(Modifier.verticalScroll(rememberScrollState())) { Limited(content = 500.dp) } }
        rule.onNodeWithTag("limit").assertHeightIsEqualTo(200.dp)
    }

    @Test
    fun aPulledSheetLeavesRoomForThePull() {
        var pull by mutableFloatStateOf(0f)
        rule.setContent { Box(Modifier.height(150.dp)) { Limited(content = 500.dp) { pull } } }
        rule.onNodeWithTag("limit").assertHeightIsEqualTo(150.dp)
        pull = 90f
        rule.onNodeWithTag("limit").assertHeightIsEqualTo(120.dp)
        pull = 9000f
        rule.onNodeWithTag("limit").assertHeightIsEqualTo(0.dp)
    }

    private fun showSheet(fontScale: Float) {
        rule.setContent {
            CompositionLocalProvider(LocalFontScale provides fontScale) {
                SheetScroll(Modifier.height(200.dp).testTag("sheet")) {
                    Box(Modifier.size(100.dp, 300.dp))
                    Box(Modifier.size(100.dp, 50.dp).testTag("end"))
                }
            }
        }
        rule.onNodeWithTag("end").assertIsNotDisplayed()
        rule.onNodeWithTag("sheet").performTouchInput { swipeUp() }
    }

    @Test
    fun aSheetScrollsAtTheLargestTextSizes() {
        showSheet(JRTextScale.ACCESSIBILITY_3)
        rule.onNodeWithTag("end").assertIsDisplayed()
    }

    @Test
    fun aSheetStaysStillAtTheUsualTextSizes() {
        showSheet(JRTextScale.MEDIUM)
        rule.onNodeWithTag("end").assertIsNotDisplayed()
    }
}
