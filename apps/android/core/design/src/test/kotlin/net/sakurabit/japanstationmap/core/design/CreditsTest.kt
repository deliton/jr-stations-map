package net.sakurabit.japanstationmap.core.design

import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.TextSource
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class CreditsTest {
    private val photo = CreditSamples.photo

    private fun bare(title: String): TextSource =
        TextSource(title, title, null, null, "CC BY-SA 4.0", null, LocalizedText("", ""))

    @Test
    fun eachPhotoAndArticleIsCreditedOnce() {
        val copy = photo.copy(id = "copy.jpg", url = "file:///copy.jpg")
        val credits = ScreenCredits.of(listOf(photo, copy), listOf(CreditSamples.ward, CreditSamples.ward))
        assertEquals(listOf(photo.id), credits.photos.map { it.id })
        assertEquals(listOf("下京区"), credits.sources.map { it.title })
        assertFalse(credits.openStreetMap)
        assertFalse(credits.isEmpty)
    }

    @Test
    fun creditsComeInOneOrder() {
        val credits =
            ScreenCredits.of(listOf(photo), listOf(CreditSamples.station), openStreetMap = true, lineShapes = true)
        val order =
            listOf(
                CreditLine.Kind.Photo,
                CreditLine.Kind.Text,
                CreditLine.Kind.OpenStreetMap,
                CreditLine.Kind.LineShapes
            )
        assertEquals(order, credits.lines.map { it.kind })
        assertTrue(ScreenCredits.of().isEmpty)
        assertFalse(ScreenCredits.of(lineShapes = true).isEmpty)
    }

    @Test
    fun aScreenWithAStillMapCreditsTheMapAndItsData() {
        val credits = ScreenCredits.of(lineShapes = true).withBaseMap()
        val order = listOf(CreditLine.Kind.OpenStreetMap, CreditLine.Kind.BaseMap, CreditLine.Kind.LineShapes)
        assertEquals(order, credits.lines.map { it.kind })
        assertEquals(ScreenCredits.OPEN_MAP_TILES_PAGE, CreditLine.baseMap.name.url)
        assertEquals("CC\u00A0BY\u00A04.0", CreditLine.baseMap.license.text)
    }

    @Test
    fun articlesWithoutALinkAreKeptApartByTitle() {
        val sources = listOf(bare("A"), bare("B"), bare("A"))
        assertEquals(listOf("A", "B"), ScreenCredits.of(sources = sources).sources.map { it.title })
    }

    @Test
    fun eachLineLinksItsSourceAndLicence() {
        val line = CreditLine.of(photo)
        assertEquals(CreditLink("Wikimedia Commons user"), line.name)
        assertEquals(photo.sourceUrl, line.license.url)
        val text = CreditLine.of(CreditSamples.ward)
        assertEquals(CreditSamples.ward.url, text.name.url)
        assertEquals("CC\u00A0BY-\u2060SA\u00A04.0", text.license.text)
        assertEquals(CreditSamples.ward.licenseUrl, text.license.url)
        assertNull(CreditLine.of(bare("A")).name.url)
        assertEquals(ScreenCredits.OPEN_DATABASE_LICENSE, CreditLine.openStreetMap.license.url)
        assertEquals(ScreenCredits.ATTRIBUTION_LICENSE, CreditLine.lineShapes.license.url)
    }
}
