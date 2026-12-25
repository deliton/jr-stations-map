package net.sakurabit.japanstationmap.feature.map

import android.app.AlertDialog
import android.content.DialogInterface
import android.provider.Settings
import android.util.TypedValue
import androidx.activity.ComponentActivity
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.click
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performSemanticsAction
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipe
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import kotlin.math.abs
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.StationLanguage
import net.sakurabit.japanstationmap.core.design.JRTextScale
import net.sakurabit.japanstationmap.core.design.LocalDarkMode
import net.sakurabit.japanstationmap.core.design.LocalFontScale
import net.sakurabit.japanstationmap.core.design.LocalHoldsMotion
import net.sakurabit.japanstationmap.core.location.LocationAccess
import net.sakurabit.japanstationmap.core.location.LocationEvent
import net.sakurabit.japanstationmap.core.location.LocationModel
import net.sakurabit.japanstationmap.core.location.LocationSource
import net.sakurabit.japanstationmap.core.location.UserFix
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.maplibre.android.camera.CameraPosition
import org.maplibre.android.camera.CameraUpdateFactory
import org.maplibre.android.geometry.LatLng
import org.maplibre.android.maps.MapLibreMap
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import org.robolectric.shadows.ShadowAlertDialog

@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(
    sdk = [36],
    qualifiers = "en-rUS-w393dp-h852dp-xxhdpi",
    shadows = [PaperMap::class, PaperGlide::class],
    instrumentedPackages = ["org.maplibre.android"]
)
class HomeScreenTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()
    private val source = StillSource()
    private val opened = mutableListOf<MapRoute>()
    private val location = LocationModel(source, CoroutineScope(Dispatchers.Main))
    private val scene = MapScene(
        MapStores(MapFixtures.database, MapFixtures.library),
        StationLanguage.English,
        location
    )
    private val selectedId: String? get() = scene.picker.selection?.detail?.id
    private lateinit var map: MapLibreMap
    private var isDark by mutableStateOf(false)
    private var isCovered by mutableStateOf(false)

    @Before
    fun clear() {
        PaperMap.clear()
        rule.activity.vulkan(isThere = true)
    }

    private fun home(fontScale: Float = JRTextScale.MEDIUM) {
        rule.setContent {
            CompositionLocalProvider(
                LocalHoldsMotion provides true,
                LocalDarkMode provides isDark,
                LocalFontScale provides fontScale
            ) {
                HomeScreen(scene, HomeActions({ opened += it }, {}, {}), isCovered = isCovered)
            }
        }
        rule.runOnUiThread { PaperMap.open(rule.activity.window.decorView)?.getMapAsync { map = it } }
        until { scene.picker.selection != null }
        rule.waitForIdle()
    }

    private fun until(isDone: () -> Boolean) {
        repeat(PATIENCE) {
            rule.waitForIdle()
            if (isDone()) return
            Thread.sleep(10)
        }
        throw AssertionError("nothing came after $PATIENCE looks")
    }

    private fun turn(change: CameraPosition.Builder.() -> Unit) {
        val next = CameraPosition.Builder(PaperMap.camera).apply(change).build()
        rule.runOnUiThread { map.moveCamera(CameraUpdateFactory.newCameraPosition(next)) }
        rule.waitForIdle()
    }

    private fun pull(up: Int, from: Float = 0.1f) {
        rule.onNodeWithTag("map.sheet").performTouchInput {
            val start = Offset(centerX, height * from)
            swipe(start, start.copy(y = start.y - up.dp.toPx()), durationMillis = 600)
        }
        rule.waitForIdle()
    }

    @Test
    fun opensOnKyotoWithItsStation() {
        home()
        assertEquals(MapFixtures.KYOTO, selectedId)
        assertEquals(MapFixtures.kyotoCentre.latitude, checkNotNull(PaperMap.camera.target).latitude, 0.0001)
        rule.onNodeWithTag("map.sheet.open").assertIsDisplayed().performClick()
        rule.onNodeWithTag("map.sheet.nearby").performClick()
        val expected = listOf(MapRoute.Station(MapFixtures.KYOTO), MapRoute.Nearby(MapFixtures.KYOTO))
        assertEquals(expected, opened)
    }

    @Test
    fun movingTheMapSelectsNothingAndTheCompassTurnsItBack() {
        home()
        turn {
            target(LatLng(35.6812, 139.7671))
            bearing(40.0)
        }
        assertEquals(MapFixtures.KYOTO, selectedId)
        assertEquals(35.6812, checkNotNull(scene.sight).center.latitude, 0.0001)
        rule.onNodeWithTag("map.compass").performClick()
        rule.waitForIdle()
        assertEquals(0.0, PaperMap.camera.bearing, 0.0)
        assertEquals(listOf(MapCamera.GLIDE_MILLIS), PaperMap.glides)
    }

    @Test
    fun aSlowPinchZoomsTheMapAndSelectsNothing() {
        home()
        val before = checkNotNull(scene.sight).scale
        rule.runOnUiThread {
            fingers().pinch(from = 80.0, to = 240.0, millis = 2_000)
        }
        rule.waitForIdle()
        assertTrue(checkNotNull(scene.sight).scale > before * 1.5)
        assertEquals(MapFixtures.KYOTO, selectedId)
    }

    private fun fingers() = Fingers(rule.density.density, PlanePoint(196.0, 370.0), rule.activity::dispatchTouchEvent)

    @Test
    fun aTwistTurnsTheMapAndShowsTheCompass() {
        home()
        rule.runOnUiThread { fingers().twist(degrees = 60.0, millis = 800) }
        rule.waitForIdle()
        assertTrue(abs(checkNotNull(scene.sight).heading) > 20)
        rule.onNodeWithTag("map.compass").assertIsDisplayed()
    }

    @Test
    fun aTiltedMapPutsThingsWhereTheMapSays() {
        home()
        turn { tilt(30.0) }
        val spot = checkNotNull(scene.project(MapFixtures.kyotoCentre.copy(latitude = 40.0)))
        assertEquals(40.0 - MapFixtures.kyotoCentre.latitude, spot.y, 0.001)
    }

    @Test
    fun aTapOnTheMapSelectsTheStationUnderTheFinger() {
        home()
        val station = scene.marks.stations.first { it.id != MapFixtures.KYOTO && isOpen(it.place) }
        val spot = checkNotNull(scene.project(station.place))
        rule.onNodeWithTag("map").performTouchInput { click(Offset(spot.x.dp.toPx(), spot.y.dp.toPx())) }
        until { selectedId == station.id }
        rule.onNodeWithTag("map.station.${station.id}").assertIsSelected()
    }

    private fun isOpen(place: Coordinate): Boolean {
        val spot = scene.project(place) ?: return false
        return spot.x in 40.0..350.0 && spot.y in 230.0..520.0 &&
            MapTouch.target(scene, spot) is MapTarget.Station
    }

    @Test
    fun aStationAndAPlaceCanBeChosenWithoutSeeingTheMap() {
        home()
        val station = scene.marks.stations.first { it.id != MapFixtures.KYOTO }
        rule.onNodeWithTag("map.station.${station.id}").performSemanticsAction(SemanticsActions.OnClick)
        until { selectedId == station.id }
        rule.waitForIdle()
        val pin = scene.places.pins.first()
        rule.onNodeWithTag("map.place.${pin.id}").performSemanticsAction(SemanticsActions.OnClick)
        rule.waitForIdle()
        rule.onNodeWithTag("map.callout").assertExists()
        assertEquals(pin, scene.places.selected)
        assertEquals(station.id, selectedId)
    }

    @Test
    fun pullingTheSheetToTheTopOpensTheStationAtOnce() {
        home()
        pull(up = 60)
        assertEquals(emptyList<MapRoute>(), opened)
        val rest = top()
        pull(up = 400)
        assertEquals(listOf<MapRoute>(MapRoute.Station(MapFixtures.KYOTO, isPulled = true)), opened)
        assertTrue(top() < 60)
        isCovered = true
        rule.waitForIdle()
        assertEquals(rest, top(), 0.5f)
    }

    private fun top(): Float = rule.onNodeWithTag("map.sheet").getUnclippedBoundsInRoot().top.value

    @Test
    fun largeTextStillPullsTheSheet() {
        home(JRTextScale.ACCESSIBILITY_3)
        pull(up = 500, from = 0.5f)
        assertEquals(listOf<MapRoute>(MapRoute.Station(MapFixtures.KYOTO, isPulled = true)), opened)
    }

    @Test
    fun pushingTheSheetDownClosesIt() {
        home()
        pull(up = -200)
        assertNull(selectedId)
        rule.onNodeWithTag("map.sheet").assertDoesNotExist()
        turn { target(LatLng(35.6812, 139.7671)) }
        assertNull(selectedId)
    }

    @Test
    fun theAreaOpensFromItsChipAndClosesToTheStation() {
        home()
        rule.onNodeWithTag("map.area.chip").performClick()
        rule.onNodeWithTag("map.area").assertIsDisplayed()
        rule.onNodeWithTag("map.area.close").performClick()
        rule.onNodeWithTag("map.area").assertDoesNotExist()
        rule.onNodeWithTag("map.sheet").assertIsDisplayed()
    }

    @Test
    fun theDarkMapHasItsOwnStyle() {
        home()
        isDark = true
        until { PaperMap.styles.size == 2 }
        assertNotEquals(PaperMap.styles.first(), PaperMap.styles.last())
    }

    @Test
    fun whereThePersonIsPutsTheMapOnTheNearestStation() {
        source.access = LocationAccess.Allowed
        location.receive(LocationEvent.Access(LocationAccess.Allowed))
        location.receive(LocationEvent.Fix(UserFix(Coordinate(35.6745, 139.7628), 10.0)))
        home()
        until { selectedId == MapFixtures.YURAKUCHO }
        rule.waitForIdle()
        rule.onNodeWithTag("map.sheet.nearest").assertIsDisplayed()
        rule.onNodeWithTag("map.user").assertExists()
        assertTrue(abs(checkNotNull(PaperMap.camera.target).latitude - 35.6745) < 0.01)
        assertEquals(1, source.starts)
        isCovered = true
        rule.waitForIdle()
        assertTrue(source.stops > 0)
    }

    @Test
    fun withoutPermissionTheLocationButtonLeadsToTheSettings() {
        location.receive(LocationEvent.Access(LocationAccess.Denied))
        home()
        rule.onNodeWithTag("map.locate").performClick()
        rule.waitForIdle()
        val alert = ShadowAlertDialog.getLatestDialog() as AlertDialog
        assertTrue(alert.isShowing)
        rule.runOnUiThread { alert.getButton(DialogInterface.BUTTON_POSITIVE).performClick() }
        rule.waitForIdle()
        assertNull(scene.locator.notice)
        val settings = shadowOf(rule.activity).nextStartedActivity.action
        assertTrue(settings in listOf(Settings.ACTION_LOCATION_SOURCE_SETTINGS, SETTINGS_OF_THE_APP))
    }

    @Test
    fun aPhoneThatCannotDrawTheMapSaysSoAndKeepsTheStationSheet() {
        rule.activity.vulkan(isThere = false)
        rule.setContent { HomeScreen(scene, HomeActions({ opened += it }, {}, {})) }
        until { scene.picker.selection != null }
        rule.waitForIdle()
        rule.onNodeWithText("This phone can't draw the map").assertIsDisplayed()
        rule.onNodeWithTag("map").assertDoesNotExist()
        assertEquals(MapFixtures.KYOTO, selectedId)
        rule.onNodeWithTag("home.search").assertIsDisplayed()
        val message = rule.onNodeWithTag("status.message").getUnclippedBoundsInRoot()
        val sheet = rule.onNodeWithTag("map.sheet").getUnclippedBoundsInRoot()
        assertTrue(
            "the message ends at ${message.bottom}, the sheet starts at ${sheet.top}",
            message.bottom <= sheet.top
        )
        rule.onNodeWithTag("map.sheet.open").performClick()
        assertEquals(listOf<MapRoute>(MapRoute.Station(MapFixtures.KYOTO)), opened)
    }

    @Test
    fun theQuestionAboutTheLocationIsAsLightOrAsDarkAsTheApp() {
        location.receive(LocationEvent.Access(LocationAccess.Denied))
        home()
        rule.onNodeWithTag("map.locate").performClick()
        rule.waitForIdle()
        assertTrue(isAlertLight())
        isDark = true
        rule.waitForIdle()
        assertFalse(isAlertLight())
    }

    private fun isAlertLight(): Boolean {
        val light = TypedValue()
        ShadowAlertDialog.getLatestDialog().context.theme.resolveAttribute(android.R.attr.isLightTheme, light, true)
        return light.data != 0
    }

    private companion object {
        const val PATIENCE = 500
        const val SETTINGS_OF_THE_APP = Settings.ACTION_APPLICATION_DETAILS_SETTINGS
    }
}

class StillSource : LocationSource {
    override var access = LocationAccess.Undecided
    override var onEvent: ((LocationEvent) -> Unit)? = null
    var starts = 0
        private set
    var stops = 0
        private set

    override fun ask() = Unit

    override fun start() {
        starts += 1
    }

    override fun stop() {
        stops += 1
    }
}
