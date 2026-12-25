package net.sakurabit.japanstationmap.feature.map

import android.graphics.Bitmap
import android.os.SystemClock
import android.view.InputDevice
import android.view.MotionEvent
import android.view.MotionEvent.PointerCoords
import android.view.MotionEvent.PointerProperties
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.Box
import androidx.compose.runtime.CompositionLocalProvider
import androidx.test.core.app.ActivityScenario
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import java.io.File
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.cancel
import kotlinx.coroutines.runBlocking
import net.sakurabit.japanstationmap.core.data.BundledStations
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.PlanePoint
import net.sakurabit.japanstationmap.core.data.StationLanguage
import net.sakurabit.japanstationmap.core.design.LocalDarkMode
import net.sakurabit.japanstationmap.core.location.LocationAccess
import net.sakurabit.japanstationmap.core.location.LocationEvent
import net.sakurabit.japanstationmap.core.location.LocationModel
import net.sakurabit.japanstationmap.core.location.LocationSource
import net.sakurabit.japanstationmap.core.location.UserFix
import org.junit.After
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class MapPicturesTest {
    private val phone = InstrumentationRegistry.getInstrumentation()
    private val folder = File(phone.targetContext.getExternalFilesDir(null), "pictures").apply { mkdirs() }
    private val scope = CoroutineScope(Dispatchers.Main)
    private lateinit var scene: MapScene
    private var density = 1f

    @After
    fun end() = scope.cancel()

    @Test
    fun kyoto() {
        open("kyoto", fix = null)
        pause(20_000)
        shoot("kyoto-1-open")
        val before = scene.sight
        swipe(PlanePoint(200.0, 420.0), PlanePoint(120.0, 330.0))
        shoot("kyoto-2-moving")
        pause(4000)
        note("kyoto drag after selection: $before -> ${scene.sight}")
        shoot("kyoto-3-dragged")
        val station = scene.marks.stations.first { near(it.place) && it.id != scene.marks.selected?.id }
        tap(checkNotNull(scene.project(station.place)))
        SystemClock.sleep(120)
        shoot("kyoto-4-growing")
        pause(3000)
        note("tapped ${station.title}, selected ${scene.picker.selection?.detail?.summary?.name}")
        shoot("kyoto-5-station")
        val selected = scene.sight
        swipe(PlanePoint(200.0, 330.0), PlanePoint(260.0, 400.0))
        pause(2000)
        note("first drag after a tap: $selected -> ${scene.sight}")
        scene.places.pins.firstOrNull { near(it.coordinate) }?.let { pin ->
            val tip = checkNotNull(scene.project(pin.coordinate))
            tap(PlanePoint(tip.x, tip.y - 20))
            pause(2000)
            note("tapped ${pin.name}, selected ${scene.places.selected?.name}")
            shoot("kyoto-6-place")
        }
        pinch(from = 60.0, to = 200.0)
        shoot("kyoto-7-zooming")
        pause(6000)
        shoot("kyoto-8-close")
        repeat(4) { pinch(from = 200.0, to = 50.0) }
        pause(8000)
        shoot("kyoto-9-far")
    }

    @Test
    fun tokyo() {
        open("tokyo", UserFix(Coordinate(35.6815, 139.7665), 20.0))
        pause(20_000)
        shoot("tokyo-1-open")
        pinch(from = 200.0, to = 90.0)
        pause(6000)
        shoot("tokyo-2-wide")
        repeat(3) { pinch(from = 200.0, to = 50.0) }
        pause(8000)
        shoot("tokyo-3-japan")
    }

    @Test
    fun names() {
        open("names", fix = null)
        pause(20_000)
        val nijo = checkNotNull(scene.project(Coordinate(35.0107, 135.7424)))
        val inari = checkNotNull(scene.project(Coordinate(34.9668, 135.7705)))
        val grow = 154 / (inari.x - nijo.x)
        note("grow $grow")
        if (grow > 1) pinch(from = 70.0, to = 70 * grow) else pinch(from = 200.0, to = 200 * grow)
        pause(6000)
        shoot("names-1-kyoto-like-the-iphone")
    }

    @Test
    fun dark() {
        open("dark", UserFix(Coordinate(34.6937, 135.5023), 20.0), isDark = true)
        pause(20_000)
        shoot("dark-1-osaka")
    }

    private fun open(name: String, fix: UserFix?, isDark: Boolean = false) {
        note("== $name")
        val context = phone.targetContext
        density = context.resources.displayMetrics.density
        val stations = BundledStations(context)
        val stores = runBlocking { MapStores(stations.map(), stations.library()) }
        val location = LocationModel(FixedSource(fix), scope)
        ActivityScenario.launch(ComponentActivity::class.java).onActivity { activity ->
            scene = MapScene(stores, StationLanguage.English, location)
            val bars = if (isDark) SystemBarStyle.dark(0) else SystemBarStyle.light(0, 0)
            activity.enableEdgeToEdge(bars, bars)
            activity.window.isNavigationBarContrastEnforced = false
            activity.setContent {
                CompositionLocalProvider(LocalDarkMode provides isDark) {
                    Box { HomeScreen(scene, HomeActions({}, {}, {})) }
                }
            }
        }
    }

    private fun near(place: Coordinate): Boolean {
        val spot = scene.project(place) ?: return false
        return spot.x in 60.0..330.0 && spot.y in 260.0..480.0
    }

    private fun pause(millis: Long) = SystemClock.sleep(millis)

    private fun shoot(name: String) {
        val picture = phone.uiAutomation.takeScreenshot() ?: return note("no picture $name")
        File(folder, "$name.png").outputStream().use { picture.compress(Bitmap.CompressFormat.PNG, 100, it) }
        note("$name: ${scene.map.status}, ${scene.sight}")
    }

    private fun note(line: String) = File(folder, "notes.txt").appendText("$line\n")

    private fun tap(point: PlanePoint) = move(listOf(listOf(point)), millis = 60)

    private fun swipe(from: PlanePoint, to: PlanePoint) = move(listOf(between(from, to)), millis = 400)

    private fun pinch(from: Double, to: Double) {
        val middle = scene.window.focus
        val left = between(PlanePoint(middle.x - from / 2, middle.y), PlanePoint(middle.x - to / 2, middle.y))
        val right = between(PlanePoint(middle.x + from / 2, middle.y), PlanePoint(middle.x + to / 2, middle.y))
        move(listOf(left, right), millis = 500)
    }

    private fun between(from: PlanePoint, to: PlanePoint): List<PlanePoint> =
        (0..24).map { from + (to - from) * (it / 24.0) }

    private fun move(fingers: List<List<PlanePoint>>, millis: Long) {
        val start = SystemClock.uptimeMillis()
        send(start, MotionEvent.ACTION_DOWN, fingers.take(1).map { it.first() })
        if (fingers.size > 1) {
            val second = 1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT
            send(start, MotionEvent.ACTION_POINTER_DOWN or second, fingers.map { it.first() })
        }
        for (step in fingers.first().indices) {
            SystemClock.sleep(millis / fingers.first().size)
            send(start, MotionEvent.ACTION_MOVE, fingers.map { it[step] })
        }
        if (fingers.size > 1) {
            val second = 1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT
            send(start, MotionEvent.ACTION_POINTER_UP or second, fingers.map { it.last() })
        }
        send(start, MotionEvent.ACTION_UP, fingers.take(1).map { it.last() })
    }

    private fun send(start: Long, action: Int, points: List<PlanePoint>) {
        val hands =
            points.mapIndexed { index, _ ->
                PointerProperties().apply {
                    id = index
                    toolType = MotionEvent.TOOL_TYPE_FINGER
                }
            }
        val spots =
            points.map {
                PointerCoords().apply {
                    x = (it.x * density).toFloat()
                    y = (it.y * density).toFloat()
                    pressure = 1f
                    size = 1f
                }
            }
        val event =
            MotionEvent.obtain(
                start, SystemClock.uptimeMillis(), action, points.size, hands.toTypedArray(), spots.toTypedArray(),
                0, 0, 1f, 1f, 0, 0, InputDevice.SOURCE_TOUCHSCREEN, 0
            )
        phone.sendPointerSync(event)
        event.recycle()
    }
}

private class FixedSource(private val fix: UserFix?) : LocationSource {
    override val access = if (fix == null) LocationAccess.Denied else LocationAccess.Allowed
    override var onEvent: ((LocationEvent) -> Unit)? = null

    override fun ask() = Unit

    override fun start() {
        if (fix != null) onEvent?.invoke(LocationEvent.Fix(fix))
    }

    override fun stop() = Unit
}
