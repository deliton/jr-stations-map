package net.sakurabit.japanstationmap.feature.places

import android.util.Size
import java.io.File
import kotlinx.coroutines.test.runTest
import net.sakurabit.japanstationmap.core.data.DatasetInfo
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.StationLibrary
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36])
class CreditRowsTest {
    private fun Char.isAscii() = code < 128

    @Test
    fun creditRowsAddTheFetchDate() = runTest {
        val dataset = StationLibrary(File(checkNotNull(System.getProperty("jr.database")))).dataset()
        val rows = CreditRows.of(dataset)
        assertEquals(DataSource.entries.size + 1, rows.size)
        assertEquals(CreditRows.day(checkNotNull(dataset.fetchedOn)), rows.last().value)
        val undated = DatasetInfo(schemaVersion = 4, fetchedOn = null, stationCount = 0, placeCount = 0)
        assertEquals(DataSource.entries.map { it.credit }, CreditRows.of(undated))
    }

    @Test
    fun everySourceIsNamedInBothLanguages() {
        for (source in DataSource.entries) {
            val credit = source.credit
            assertTrue(credit.key.japanese.any { !it.isAscii() })
            assertTrue(credit.key.english.all { it.isAscii() })
            assertNotEquals(credit.value.japanese, credit.value.english)
        }
    }

    @Test
    fun theSourcesCreditWikipediaAndTheMapsMakers() {
        val texts = DataSource.Texts.source
        assertTrue("ウィキペディア" in texts.japanese)
        assertTrue("Wikipedia" in texts.english && "CC BY-SA 4.0" in texts.english)
        for (maker in listOf("OpenFreeMap", "OpenMapTiles", "OpenStreetMap", "MapLibre")) {
            assertTrue(maker in DataSource.BaseMap.source.english && maker in DataSource.BaseMap.source.japanese)
        }
    }

    @Test
    fun theFetchDateIsWrittenOutInEachLanguage() {
        assertEquals(LocalizedText("2026年12月21日", "21 December 2026"), CreditRows.day("2026-12-21"))
        assertEquals(LocalizedText("soon", "soon"), CreditRows.day("soon"))
    }

    @Test
    fun pagesOpenInTheLanguageOfTheApp() {
        assertEquals("https://japanstationmap.sakurabit.net/ja/privacy", AppPage.Privacy.url(isJapanese = true))
        assertEquals("https://japanstationmap.sakurabit.net/en/support", AppPage.Support.url(isJapanese = false))
    }

    @Test
    fun aDrawnPhotoHasTheSizeInItsAddress() {
        for (size in listOf(DrawnPhoto.tall, DrawnPhoto.landscape, DrawnPhoto.wide)) {
            assertEquals(size, DrawnPhoto.size(DrawnPhoto.url(size)))
        }
        val shapes = (1..30).map { DrawnPhoto.size("https://example.org/$it.jpg") }.toSet()
        assertEquals(setOf(Size(300, 600), Size(400, 300), Size(600, 120)), shapes)
    }
}
