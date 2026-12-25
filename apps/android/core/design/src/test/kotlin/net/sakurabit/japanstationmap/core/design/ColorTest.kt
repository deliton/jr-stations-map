package net.sakurabit.japanstationmap.core.design

import android.database.sqlite.SQLiteDatabase
import androidx.test.ext.junit.runners.AndroidJUnit4
import kotlin.math.abs
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config

@RunWith(AndroidJUnit4::class)
@Config(sdk = [36])
class ColorTest {
    private val graphics = 3.0
    private val pages = listOf(JRColor.BgPage, JRColor.Surface, JRColor.SurfaceSecondary)
    private val pageText =
        listOf(
            JRColor.Ink,
            JRColor.TextBody,
            JRColor.TextLabel,
            JRColor.TextSecondary,
            JRColor.TextMuted,
            JRColor.HistoryText
        )
    private val darkSurfaces = listOf(JRColor.InkSurface, JRColor.ChromeButton)
    private val darkText =
        listOf(
            JRColor.OnDark,
            JRColor.OnDarkBody,
            JRColor.OnDarkSecondary,
            JRColor.OnDarkMuted,
            JRColor.HistoryOnDark
        )
    private val otherText =
        listOf(
            JRColor.TextSecondary to JRColor.SurfaceSunken,
            JRColor.OnFloating to JRColor.Floating,
            JRColor.OnFloatingSecondary to JRColor.Floating,
            JRColor.OnPrimary to JRColor.PrimaryFill,
            JRColor.OnColored to JRColor.AccentStrong,
            JRColor.OnSights to JRColor.Sights
        )
    private val icons =
        listOf(
            JRColor.OnColored to JRColor.History,
            JRColor.OnSights to JRColor.Sights,
            JRColor.Accent to JRColor.Floating,
            JRColor.TextLabel to JRColor.SurfaceSunken
        )

    @Test
    fun everyColourIsTheOneInTheIosAssets() {
        val assets = IosFiles.colorSets()
        val colors = JRColor.entries.associateBy { it.token.filter(Char::isLetterOrDigit).lowercase() }
        assertTrue(assets.size > 80)
        for ((name, values) in assets) {
            val color = colors[name.lowercase()] ?: colors[name.lowercase().removeSuffix("ed")]
            checkNotNull(color) { "$name is missing" }
            assertEquals(name, values.first(), color.light)
            assertEquals("$name in the dark", values.last(), color.dark)
        }
    }

    @Test
    fun textStandsOutInLightAndDarkMode() {
        val pairs =
            pageText.flatMap { text -> pages.map { text to it } } +
                darkText.flatMap { text -> darkSurfaces.map { text to it } } + otherText
        for (pair in pairs) assertContrast(pair, Contrast.TEXT)
    }

    @Test
    fun iconsStandOutInLightAndDarkMode() {
        for (pair in icons) assertContrast(pair, graphics)
    }

    private fun assertContrast(pair: Pair<JRColor, JRColor>, minimum: Double) {
        for (isDark in listOf(false, true)) {
            val ratio = rgb(pair.first, isDark).contrast(rgb(pair.second, isDark))
            assertTrue("${pair.first} on ${pair.second} is $ratio, dark $isDark", ratio >= minimum)
        }
    }

    private fun rgb(color: JRColor, isDark: Boolean): SRGB = SRGB(color.argb(isDark) and 0xFFFFFF)

    @Test
    fun contrastFollowsTheWcagFormula() {
        assertEquals(21.0, SRGB.white.contrast(SRGB(0.0, 0.0, 0.0)), 0.0)
        assertEquals(4.48, SRGB.white.contrast(SRGB(0x777777)), 0.01)
        assertEquals(SRGB.ink, SRGB(0x0B1220))
        assertEquals(SRGB.ink, rgb(JRColor.Ink, isDark = false))
    }

    @Test
    fun everyLineBadgeInTheBundledDataIsReadable() {
        val colors = bundledLineColors()
        assertTrue(colors.size > 100)
        for (hex in colors) {
            val swatch = LineColor.swatch(hex)
            assertTrue("$hex", swatch.label.contrast(swatch.fill) >= Contrast.TEXT)
        }
    }

    private fun bundledLineColors(): List<String?> {
        val file = IosFiles.database.path
        return SQLiteDatabase.openDatabase(file, null, SQLiteDatabase.OPEN_READONLY).use { database ->
            database.rawQuery("SELECT DISTINCT color FROM line", null).use { rows ->
                buildList { while (rows.moveToNext()) add(rows.getString(0)) }
            }
        }
    }

    @Test
    fun badgesKeepTheirColourAndOnlyDarkenALittle() {
        assertEquals(LineSwatch(SRGB(0xFFD400), SRGB.ink), LineColor.swatch("FFD400"))
        val blue = LineColor.swatch("1E88FF")
        assertEquals(SRGB.white, blue.label)
        assertNotEquals(SRGB(0x1E88FF), blue.fill)
        assertTrue(abs(SRGB(0x1E88FF).mixed(SRGB.ink, 0.2).red - blue.fill.red) < 1e-9)
        assertEquals(LineSwatch(SRGB(0x003399), SRGB.white), LineColor.swatch("003399"))
        assertEquals(SRGB.white, LineColor.swatch(null).label)
        assertEquals(LineColor.fallback, LineColor.color("not a colour"))
    }

    @Test
    fun sampleLinesUseTheirDesignColour() {
        val designed =
            mapOf(
                LineSamples.kyoto to JRColor.LineKyoto,
                LineSamples.biwako to JRColor.LineBiwako,
                LineSamples.sagano to JRColor.LineSagano,
                LineSamples.nara to JRColor.LineNara,
                LineSamples.shinkansen to JRColor.LineShinkansen
            )
        for ((line, color) in designed) {
            assertEquals(LineSwatch.of(rgb(color, isDark = false)).fill.color, line.badge.fill.color)
        }
    }
}
