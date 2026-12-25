package net.sakurabit.japanstationmap

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.isSelected
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipe
import androidx.compose.ui.test.swipeLeft
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class PlaceFlowTest {
    @get:Rule
    val phone = Phone()

    private fun fivePhotos() {
        phone.start("place/Q11592098", extras = phone.drawnPhotos())
        phone.see("place.photo.0")
    }

    private fun left(tag: String) = phone.see(tag).fetchSemanticsNode().positionInRoot.x

    @Test
    fun anUnknownPlaceSaysItIsNotFoundAndGoesBack() {
        phone.start("place/none")
        phone.read("Not found")
        phone.shoot("place-not-found")
        phone.tap("screen.back")
        phone.see("home.search")
    }

    @Test
    fun kyotoTowerOpensWithItsNearestStation() {
        phone.start("place/Q1201304")
        phone.see("place.Q1201304")
        phone.read("Kyoto Tower")
        phone.reach("place.station.Q801046")
        phone.tap("place.station.Q801046")
        phone.see("station.Q801046")
    }

    @Test
    fun tojiShowsItsFactsLinksMapAndCredits() {
        phone.start("place/Q1046403")
        phone.see("place.Q1046403")
        phone.read("Tō-ji Temple")
        for (part in listOf("place.photos", "place.maps", "place.website", "place.stats")) phone.see(part)
        phone.shoot("place", settle = 6_000)
        val credits = phone.credits()
        val photos = credits.filter { it.startsWith("Photo: ") }
        assertFalse("$credits", photos.isEmpty())
        assertEquals(photos.toSet().size, photos.size)
        assertTrue(photos.all { " · " in it })
        phone.reach("place.map")
        phone.see("place.station.Q55670097")
        phone.shoot("place-map", settle = 6_000)
    }

    @Test
    fun tojiReadsInJapanese() {
        phone.start("place/Q1046403", language = "ja")
        for (text in listOf("東寺", "Googleマップで開く", "公式サイト")) phone.read(text)
        phone.shoot("place-ja", settle = 6_000)
    }

    @Test
    fun fivePhotosKeepThePageInsideTheScreenAndTheBackButtonInReach() {
        fivePhotos()
        val photo = phone.frame("place.photos")
        assertEquals(phone.glass.width, photo.width, 1f)
        assertEquals(phone.glass.width * 3 / 4, photo.height, 1f)
        val back = phone.frame("screen.back")
        assertTrue("the back button is at $back", back.left >= 0 && back.right < phone.glass.width / 2)
        phone.finger.tap(back.center)
        phone.see("home.search")
    }

    @Test
    fun eachThumbnailSelectsItsPhoto() {
        fivePhotos()
        for (index in 0 until COUNT) {
            phone.reach("place.photo.$index")
            phone.tap("place.photo.$index")
            phone.see("place.photo.$index").assertIsSelected()
        }
        phone.shoot("place-photos")
    }

    @Test
    fun theThumbnailRowFollowsTheBigPhoto() {
        fivePhotos()
        val start = left("place.photo.0")
        for (index in 1 until COUNT) {
            phone.see("place.photos").performTouchInput { swipeLeft() }
            phone.see(hasTestTag("place.photo.$index").and(isSelected()))
        }
        val shown = left("place.photo.${COUNT - 1}")
        phone.see("place.photo.${COUNT - 2}").performTouchInput {
            swipe(start = center, end = center + Offset(x = width * 3f, y = 0f))
        }
        phone.see("place.photo.0")
        assertTrue(left("place.photo.0") >= 0f && start > 0f && shown > 0f)
        phone.reach("place.photo.${COUNT - 1}").assertIsSelected()
    }

    private companion object {
        const val COUNT = 5
    }
}
