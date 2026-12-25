package net.sakurabit.japanstationmap.feature.places

import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.PlaceCategory
import net.sakurabit.japanstationmap.core.data.TravelDistance
import net.sakurabit.japanstationmap.core.design.JRIcons
import net.sakurabit.japanstationmap.core.design.PlaceFilter
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class ExploreCatalogTest {
    private val kyoto = ExploreCatalog.of(ExploreSample.kyoto)

    private fun ids(catalog: ExploreCatalog, filter: PlaceFilter) = catalog.places(filter).map { it.id }

    @Test
    fun filtersListOnlyTheCategoriesAStationHas() {
        val present = PlaceFilter.entries - PlaceFilter.Leisure
        assertEquals(present, kyoto.filters)
        assertTrue(ExploreCatalog.of(ExploreSample.oneCategory).filters.isEmpty())
        assertTrue(ExploreCatalog.of(emptyList()).filters.isEmpty())
    }

    @Test
    fun aFilterKeepsItsPlacesInTheStationsOrder() {
        assertEquals(8, kyoto.places(PlaceFilter.All).size)
        assertEquals(listOf("osm:node/5504886325"), ids(kyoto, PlaceFilter.Food))
        assertEquals(listOf("Q1201304"), ids(kyoto, PlaceFilter.View))
        assertEquals(listOf("Q147286"), ids(kyoto, PlaceFilter.Museum))
        assertEquals(
            listOf("Q910281", "Q795048", "Q11392320", "Q2166743", "Q714828"),
            ids(kyoto, PlaceFilter.Temple)
        )
    }

    @Test
    fun aStationWithOutingsShowsTheLeisureFilter() {
        val outings = ExploreCatalog.of(ExploreSample.outings)
        assertEquals(listOf(PlaceFilter.All, PlaceFilter.Leisure, PlaceFilter.Food), outings.filters)
        assertEquals(listOf("Q11528535", "Q5375437", "Q3070802"), ids(outings, PlaceFilter.Leisure))
        assertEquals(listOf("Q126123721"), ids(outings, PlaceFilter.Food))
    }

    @Test
    fun aWalkShowsMinutesAndMetres() {
        val tower = kyoto.places.first()
        assertEquals(PlaceCategory.View, tower.category)
        assertEquals(listOf(TravelDistance.Walk(4), TravelDistance.Meters(222.0)), tower.distances)
        assertNull(tower.note)
        assertEquals(JRIcons.Walker, tower.icon)
        assertNull(tower.photo)
    }

    @Test
    fun aRideShowsStopsAndTheWalkFromThatStation() {
        val inari = kyoto.places.last()
        assertEquals(PlaceCategory.Shrine, inari.category)
        assertEquals(listOf(TravelDistance.Stops(2)), inari.distances)
        assertEquals(LocalizedText("稲荷駅から徒歩4分", "4 min walk from Inari Station"), inari.note)
        assertEquals(JRIcons.Train, inari.icon)
    }

    @Test
    fun aRideWithoutAStationNameHasNoNote() {
        assertNull(ExploreCatalog.note(ExploreSample.place(ExploreSample.tofukuji, stops = 1)))
    }

    @Test
    fun aFerryShowsTheCrossingAndNoWalk() {
        val shrine = ExploreCatalog.of(ExploreSample.byFerry).places.first()
        assertEquals(listOf(TravelDistance.Ferry(10)), shrine.distances)
        assertNull(shrine.note)
        assertEquals(JRIcons.Ferry, shrine.icon)
    }
}
