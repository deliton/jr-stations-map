package net.sakurabit.japanstationmap.feature.places

import java.io.File
import kotlinx.coroutines.test.runTest
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.PlaceDetail
import net.sakurabit.japanstationmap.core.data.PlaceStation
import net.sakurabit.japanstationmap.core.data.StationDetail
import net.sakurabit.japanstationmap.core.data.StationLibrary
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.data.StationStore
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36])
class PlaceFactsTest {
    private val sanyo = LocalizedText("山陽本線", "San'yō Line")
    private val ferry = PlaceStation(StationSample.kyotoSummary, walkMinutes = 0, ferryMinutes = 10)
    private val walk = PlaceStation(StationSample.kyotoSummary, walkMinutes = 15)

    @Test
    fun categoriesReadInBothLanguages() {
        val names = mapOf(
            "temple" to LocalizedText("寺院", "Temple"),
            "shrine" to LocalizedText("神社", "Shrine"),
            "museum" to LocalizedText("博物館", "Museum"),
            "castle" to LocalizedText("城", "Castle"),
            "food" to LocalizedText("グルメ", "Food"),
            "view" to LocalizedText("展望", "Viewpoint"),
            "garden" to LocalizedText("庭園", "Garden"),
            "park" to LocalizedText("公園", "Park"),
            "nature" to LocalizedText("自然", "Nature"),
            "onsen" to LocalizedText("温泉", "Onsen"),
            "leisure" to LocalizedText("レジャー", "Leisure"),
            "roadside" to LocalizedText("道の駅", "Roadside station"),
            "historic" to LocalizedText("史跡", "Historic site"),
            "other" to LocalizedText("スポット", "Place")
        )
        for ((data, name) in names) assertEquals(name, PlaceFacts.category(data))
    }

    @Test
    fun theEyebrowAddsTheHeritageBadge() {
        val eyebrow = PlaceFacts.eyebrow(PlaceSample.place)
        assertEquals(LocalizedText("寺院 · ユネスコ世界遺産", "Temple · UNESCO World Heritage"), eyebrow)
        assertEquals("National Treasure", PlaceFacts.heritage("national_treasure")?.english)
        assertNull(PlaceFacts.heritage(null))
        assertEquals("Food", PlaceFacts.eyebrow(PlaceSample.bare.place).english)
    }

    @Test
    fun theSubtitleJoinsTheFormalNameAndTheCity() {
        val subtitle = PlaceFacts.subtitle(PlaceSample.place)
        assertEquals(LocalizedText("正式名称は教王護国寺 · 京都市南区", "Formally 教王護国寺 · Minami-ku, Kyoto"), subtitle)
        assertNull(PlaceFacts.subtitle(PlaceSample.bare.place))
    }

    @Test
    fun theFoundingYearIsNamedForTheKindOfPlace() {
        val labels = mapOf(
            "castle" to R.string.place_founded_castle,
            "museum" to R.string.place_founded_museum,
            "view" to R.string.place_founded_business,
            "food" to R.string.place_founded_food,
            "temple" to R.string.place_founded,
            "roadside" to R.string.place_founded_business,
            "onsen" to R.string.place_founded_business,
            "park" to R.string.place_founded_park,
            "leisure" to R.string.place_founded_park,
            "historic" to R.string.place_founded_building
        )
        for ((category, label) in labels) assertEquals(category, label, PlaceFacts.foundedLabel(category))
    }

    @Test
    fun aPlaceAcrossTheWaterSaysFerryAndNotWalk() {
        assertEquals("ferry", PlaceFacts.trip(ferry).id)
        val approach = PlaceFacts.approach(ferry, sanyo)
        assertEquals(LocalizedText("山陽本線 · フェリー10分", "San'yō Line · 10 min by ferry"), approach)
        assertEquals("About 10 min by ferry from the pier near Kyōto Station.", PlaceFacts.access(ferry).english)
        assertEquals("walk", PlaceFacts.trip(walk).id)
        assertEquals(LocalizedText("山陽本線 · 徒歩15分", "San'yō Line · 15 min walk"), PlaceFacts.approach(walk, sanyo))
        assertEquals("About 15 min walk from Kyōto Station.", PlaceFacts.access(walk).english)
    }

    @Test
    fun statsShowTheYearTheHeightAndTheWalk() {
        assertEquals(listOf("founded", "height", "walk"), PlaceFacts.stats(PlaceSample.toji).map { it.id })
        assertTrue(PlaceFacts.stats(PlaceSample.bare).isEmpty())
    }

    @Test
    fun historyIsSplitIntoParagraphs() {
        val paragraphs = PlaceFacts.paragraphs(PlaceSample.history)
        assertEquals(3, paragraphs.size)
        assertTrue(paragraphs.first().english.startsWith("Tō-ji was founded in 796"))
        val uneven = LocalizedText("一。\n\n二。", "One and two.")
        assertEquals(listOf(uneven), PlaceFacts.paragraphs(uneven))
        val loose = LocalizedText("\n\n一\n\n\n\n二\n", "\n\n a \n\n\n\nb\n")
        assertEquals(listOf(LocalizedText("一", "a"), LocalizedText("二", "b")), PlaceFacts.paragraphs(loose))
    }

    @Test
    fun goodToKnowHasTheNoteAndTheWayThere() {
        val rows = PlaceFacts.goodToKnow(PlaceSample.toji)
        assertEquals(listOf("Note", "Getting there"), rows.map { it.key.english })
        val access = LocalizedText("京都駅から徒歩約15分。", "About 15 min walk from Kyōto Station.")
        assertEquals(access, rows.last().value)
        assertTrue(PlaceFacts.goodToKnow(PlaceSample.bare).isEmpty())
    }

    @Test
    fun googleMapsOpensAtThePlace() {
        val url = "https://www.google.com/maps/search/?api=1&query=34.9806,135.7478"
        assertEquals(url, PlaceFacts.mapsUrl(PlaceSample.place))
    }

    @Test
    fun stationRowsNameUpToTwoLines() {
        val kyoto = StationSample.kyotoLine
        val nara = StationSample.naraLine
        assertEquals("JR", PlaceFacts.lineSummary(emptyList()).english)
        assertEquals("JR京都線", PlaceFacts.lineSummary(listOf(kyoto)).japanese)
        assertEquals("JR Kyoto Line, Nara Line", PlaceFacts.lineSummary(listOf(kyoto, nara)).english)
        val three = PlaceFacts.lineSummary(listOf(kyoto, nara, kyoto))
        assertEquals(LocalizedText("JR京都線・奈良線ほか", "JR Kyoto Line, Nara Line, and more"), three)
    }

    @Test
    fun creditsCollectEachPhotoAuthorOnceAndTheMap() {
        val credits = PlaceSample.place.credits
        assertEquals(5, PlaceSample.place.photos.size)
        assertEquals(listOf("Toji-1.jpg", "Toji-3.jpg", "Toji-5.jpg"), credits.photos.map { it.id })
        assertTrue(credits.openStreetMap && credits.baseMap)
        assertTrue(PlaceSample.bare.place.credits.openStreetMap)
    }

    @Test
    fun thePagerStaysInsideThePhotos() {
        val last = PhotoPager(count = 3, wanted = 7)
        assertEquals(2, last.index)
        assertEquals(2, last.next().index)
        assertEquals(0, last.previous().previous().previous().index)
        assertEquals(1, last.select(1).index)
        assertEquals(0, PhotoPager(count = 0).index)
    }

    @Test
    fun theMapFramesThePlaceAndItsStations() {
        val place = Coordinate(34.98, 135.74)
        val region = PlaceMapFrame.region(place, listOf(Coordinate(34.99, 135.76)))
        assertEquals(34.985, region.center.latitude, 0.0001)
        assertEquals(0.032, region.longitudeSpan, 0.0001)
        assertEquals(PlaceMapFrame.MINIMUM_SPAN, PlaceMapFrame.region(place, emptyList()).latitudeSpan, 0.0)
    }

    @Test
    fun contentBringsTheLinesOfTheNearestStations() = runTest {
        val library = StationLibrary(File(checkNotNull(System.getProperty("jr.database"))))
        val nearest = checkNotNull(PlaceContent.load("Q1201304", library)).stations.first()
        assertEquals("Q801046", nearest.id)
        assertFalse(nearest.lines.isEmpty())
        assertNull(PlaceContent.load("none", library))
        assertNull(PlaceContent.load("Q1201304", null))
        val missing = PlaceContent.load("Q1046403", StationlessStore(library))
        assertNotNull(missing)
        assertEquals(listOf(emptyList<Any>()), missing?.stations?.map { it.lines })
    }

    private class StationlessStore(library: StationStore) : StationStore by library {
        override suspend fun station(id: String): StationDetail? = null

        override suspend fun place(id: String): PlaceDetail = PlaceSample.place
    }
}
