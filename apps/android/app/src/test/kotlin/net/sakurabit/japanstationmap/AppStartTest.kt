package net.sakurabit.japanstationmap

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.test.ext.junit.runners.AndroidJUnit4
import java.io.File
import java.io.OutputStream
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config

@RunWith(AndroidJUnit4::class)
@Config(sdk = [36])
class AppStartTest {
    @get:Rule
    val app = createAndroidComposeRule<MainActivity>()

    @Test
    fun opensInEnglish() {
        app.onNodeWithText("Station Map").assertIsDisplayed()
    }

    @Test
    @Config(qualifiers = "ja")
    fun opensInJapanese() {
        app.onNodeWithText("日本駅マップ").assertIsDisplayed()
    }

    @Test
    fun shipsTheSharedDatabaseWhole() {
        val source = File(checkNotNull(System.getProperty("jr.database")))
        val shipped = app.activity.assets.open(source.name).use { stream ->
            stream.copyTo(OutputStream.nullOutputStream())
        }
        assertEquals(source.length(), shipped)
    }
}
