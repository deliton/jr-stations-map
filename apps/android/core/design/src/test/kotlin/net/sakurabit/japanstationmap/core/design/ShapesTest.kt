package net.sakurabit.japanstationmap.core.design

import androidx.compose.ui.graphics.Color
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.PlaceCategory
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ShapesTest {
    @Test
    fun timelineSpreadsErasFromFirstToLast() {
        assertEquals((0..7).toList(), (0..7).map { TimelineEra.index(it, count = 8) })
        assertEquals(listOf(0, 4, 7), (0..2).map { TimelineEra.index(it, count = 3) })
        assertEquals(0, TimelineEra.index(0, count = 1))
        assertEquals(TimelineEra.dots.size, TimelineEra.years.size)
    }

    @Test
    fun interchangeRingGivesEachLineAnEqualSlice() {
        val sectors = InterchangeHubFrame.sectors(listOf(LineSamples.kyoto, LineSamples.nara))
        assertEquals(listOf(-90f, 90f), sectors.map { it.start })
        assertEquals(listOf(180f, 180f), sectors.map { it.sweep })
        assertEquals(listOf(LineSamples.kyoto.color, LineSamples.nara.color), sectors.map { it.color })
    }

    @Test
    fun interchangeRingUsesOneColourOnceAndNeverStaysEmpty() {
        val twin = RailLine.of(LocalizedText("別", "Other"), "1E88FF")
        assertEquals(
            listOf(LineSamples.kyoto.color),
            InterchangeHubFrame.ringColors(listOf(LineSamples.kyoto, twin))
        )
        assertEquals(listOf(Color.White), InterchangeHubFrame.ringColors(listOf(LineSamples.shinkansen)))
        assertEquals(listOf(LineColor.fallback), InterchangeHubFrame.ringColors(emptyList()))
    }

    @Test
    fun aHubLabelShowsBothNamesOnlyWhenTheyFit() {
        val short = LocalizedText("京都", "Kyoto")
        val long = LocalizedText("東京国際クルーズターミナル", "Tokyo International Cruise Terminal")
        assertTrue(StationHubLabelFrame.showsBoth(short))
        assertFalse(StationHubLabelFrame.showsBoth(long))
        assertEquals(2 * 11 + 5 * 6.5 + 15, StationHubLabelFrame.width(short), 0.0)
        assertEquals(35 * 6.5 + 15, StationHubLabelFrame.width(long), 0.0)
    }

    @Test
    fun theShinkansenTagSitsOnEitherSideOfTheStation() {
        val right = ShinkansenTagFrame.box(radius = 27.0)
        val left = ShinkansenTagFrame.box(radius = 27.0, side = TagSide.Left)
        assertEquals(TagBox(5.0, -40.0, 76.0, 26.0), right)
        assertEquals(TagBox(-81.0, -40.0, 76.0, 26.0), left)
        assertEquals(2.5, ShinkansenTagFrame.box(radius = 13.5).x, 0.0)
    }

    @Test
    fun softStrokesAddUpToTheBlurredLine() {
        assertEquals(0.5, SoftStroke.normal(0.0), 1e-6)
        assertEquals(0.8413, SoftStroke.normal(1.0), 1e-4)
        val strokes = SoftStroke.blurred(width = 4.0, blur = 2.0, opacity = 0.6, steps = 8)
        assertEquals(strokes.map { it.width }.sortedDescending(), strokes.map { it.width })
        val covered = strokes.fold(0.0) { sum, stroke -> 1 - (1 - sum) * (1 - stroke.opacity) }
        val centre = 0.6 * (SoftStroke.normal(1.1875) - SoftStroke.normal(-0.8125))
        assertEquals(centre, covered, 1e-9)
    }

    @Test
    fun aRingGrowsAndFadesWhileTheOtherIsHalfABeatLater() {
        val start = ShinkansenPulseMotion.moving(0f)
        val end = ShinkansenPulseMotion.moving(1f)
        assertEquals(PulseLook(1f, 0.8f), start)
        assertEquals(2f, end.scale, 1e-4f)
        assertEquals(0f, end.opacity, 1e-4f)
        assertEquals(0.5f, ShinkansenPulseMotion.phase(0f, ring = 1), 0f)
        assertEquals(0.25f, ShinkansenPulseMotion.phase(0.75f, ring = 1), 0f)
    }

    @Test
    fun everyFilterFindsItsPlacesAndEachPlaceHasOneFilter() {
        for (category in PlaceCategory.entries) {
            assertTrue(PlaceFilter.All.matches(category))
            assertEquals("$category", 1, (PlaceFilter.entries - PlaceFilter.All).count { it.matches(category) })
        }
    }

    @Test
    fun highlightSplitsAroundTheMatch() {
        assertEquals(SearchHighlight("To", "kyo", ""), SearchHighlight.of("Tokyo", "kyo"))
        assertEquals(SearchHighlight("", "Tō", "-ji"), SearchHighlight.of("Tō-ji", "to"))
        for (query in listOf("Kyo", "  ")) {
            assertEquals(SearchHighlight("Nara Line", "", ""), SearchHighlight.of("Nara Line", query))
        }
    }

    @Test
    fun aPreviewIsFoundByAnyPartOfItsName() {
        val previews = DesignPreviews.all
        assertEquals(previews.size, previews.map { it.fileName }.distinct().size)
        assertEquals(previews, JRPreview.matching(previews, " "))
        val pins = JRPreview.matching(previews, "mappin")
        assertEquals(listOf("MapPin · Large", "MapPin · Small"), pins.map { it.name })
    }
}
