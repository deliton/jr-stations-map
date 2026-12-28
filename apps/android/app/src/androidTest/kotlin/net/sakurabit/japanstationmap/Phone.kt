package net.sakurabit.japanstationmap

import android.Manifest
import android.app.Activity
import android.app.Instrumentation
import android.app.LocaleManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Rect as AndroidRect
import android.net.ConnectivityManager
import android.os.Bundle
import android.os.LocaleList
import android.os.ParcelFileDescriptor
import android.view.WindowInsets
import android.view.accessibility.AccessibilityNodeInfo
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.SemanticsNodeInteraction
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.v2.createEmptyComposeRule
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.unit.toSize
import androidx.core.view.WindowCompat
import androidx.test.core.app.ActivityScenario
import androidx.test.platform.app.InstrumentationRegistry
import java.io.File
import net.sakurabit.japanstationmap.core.data.Coordinate
import org.junit.rules.ExternalResource
import org.junit.rules.RuleChain
import org.junit.rules.TestRule
import org.junit.runner.Description
import org.junit.runners.model.Statement

enum class Onboarding { Done, Pending, Remembered }

class Phone : TestRule {
    val compose = createEmptyComposeRule()
    private val tests: Instrumentation = InstrumentationRegistry.getInstrumentation()
    private val app: Context = tests.targetContext
    private val pictures = File(app.getExternalFilesDir(null), "pictures").apply { mkdirs() }
    private var screen: ActivityScenario<MainActivity>? = null
    private var standIn: StandIn? = null
    val finger = Finger(tests.uiAutomation)
    val density = app.resources.displayMetrics.density

    private val clean = object : ExternalResource() {
        override fun after() = leave()
    }

    override fun apply(base: Statement, description: Description): Statement =
        RuleChain.outerRule(compose).around(clean).apply(base, description)

    fun start(
        route: String? = null,
        onboarding: Onboarding = Onboarding.Done,
        language: String = "en",
        extras: Bundle = quick()
    ) {
        speak(language)
        val settings = app.getSharedPreferences(AppViewModel.SETTINGS, Context.MODE_PRIVATE)
        if (onboarding != Onboarding.Remembered) {
            settings.edit().putBoolean(CHOSEN, onboarding == Onboarding.Done).commit()
        }
        val launch = Intent(app, MainActivity::class.java).putExtras(extras)
        route?.let { launch.putExtra(LaunchOptions.ROUTE, it) }
        screen = ActivityScenario.launch(launch)
    }

    fun close() {
        screen?.close()
        screen = null
    }

    fun leave() {
        close()
        speak("")
        standIn?.close()
        standIn = null
        write(scale = 1f)
    }

    fun drawnPhotos() = quick().apply { putBoolean(LaunchOptions.DRAWN_PHOTOS, true) }

    fun quick() = Bundle().apply { putBoolean(LaunchOptions.SKIP_SPLASH, true) }

    private fun speak(language: String) {
        app.getSystemService(LocaleManager::class.java).applicationLocales = LocaleList.forLanguageTags(language)
    }

    fun write(scale: Float) = run("settings put system font_scale $scale")

    fun animate(isOn: Boolean) = run("settings put global animator_duration_scale ${if (isOn) 1 else 0}")

    fun darken(isOn: Boolean) = run("cmd uimode night ${if (isOn) "yes" else "no"}")

    fun navigate(withButtons: Boolean) {
        val kind = if (withButtons) "threebutton" else "gestural"
        run("cmd overlay enable-exclusive --category com.android.internal.systemui.navbar.$kind")
        val end = System.currentTimeMillis() + WAIT
        while ((shell("settings get secure navigation_mode").trim() == "0") != withButtons) {
            check(System.currentTimeMillis() < end) { "the phone did not change to $kind" }
            Thread.sleep(PAUSE)
        }
    }

    fun buttonBar(): Int {
        var height = 0
        checkNotNull(screen).onActivity {
            val insets = it.window.decorView.rootWindowInsets
            height = insets.getInsets(WindowInsets.Type.navigationBars()).bottom
        }
        return height
    }

    fun described(text: String): AndroidRect {
        val end = System.currentTimeMillis() + 2 * WAIT
        while (System.currentTimeMillis() < end) {
            val node = tests.uiAutomation.rootInActiveWindow?.let { find(it, text) }
            if (node != null) return AndroidRect().also(node::getBoundsInScreen)
            Thread.sleep(PAUSE)
        }
        error("nothing is described as $text")
    }

    private fun find(node: AccessibilityNodeInfo, text: String): AccessibilityNodeInfo? {
        if (node.contentDescription?.toString() == text) return node
        return (0 until node.childCount).firstNotNullOfOrNull { index -> node.getChild(index)?.let { find(it, text) } }
    }

    fun connect(isOn: Boolean) {
        val order = if (isOn) "enable" else "disable"
        run("svc wifi $order")
        run("svc data $order")
        val network = checkNotNull(app.getSystemService(ConnectivityManager::class.java))
        val end = System.currentTimeMillis() + WAIT
        while ((network.activeNetwork != null) != isOn) {
            check(System.currentTimeMillis() < end) { "the connection did not $order" }
            Thread.sleep(PAUSE)
        }
    }

    fun stand(place: Coordinate) {
        run("cmd location set-location-enabled true")
        run("appops set ${app.packageName} android:mock_location allow")
        standIn = StandIn(app, place)
    }

    private fun run(command: String) {
        val answer = shell(command)
        check("Exception" !in answer) { "$command: $answer" }
    }

    private fun shell(command: String): String {
        val answer = tests.uiAutomation.executeShellCommand(command)
        return ParcelFileDescriptor.AutoCloseInputStream(answer).use { it.readBytes().decodeToString() }
    }

    fun has(matcher: SemanticsMatcher): Boolean = compose.onAllNodes(matcher).fetchSemanticsNodes().isNotEmpty()

    fun see(matcher: SemanticsMatcher, seconds: Long = 15): SemanticsNodeInteraction {
        compose.waitUntil("nothing with ${matcher.description}", seconds * 1000) { has(matcher) }
        return compose.onAllNodes(matcher).onFirst()
    }

    fun see(tag: String, seconds: Long = 15) = see(hasTestTag(tag), seconds)

    fun read(text: String, seconds: Long = 15) = see(hasText(text), seconds)

    fun gone(tag: String) = compose.waitUntil("$tag is still there", WAIT) { !has(hasTestTag(tag)) }

    fun tap(tag: String) {
        see(tag).performClick()
    }

    fun reach(tag: String): SemanticsNodeInteraction = see(tag).performScrollTo()

    fun frame(tag: String): Rect = frame(see(tag))

    fun frame(node: SemanticsNodeInteraction): Rect = place(node.fetchSemanticsNode())

    private fun place(node: SemanticsNode): Rect = Rect(node.positionInWindow, node.size.toSize())

    val glass: Rect
        get() = app.resources.displayMetrics.let { Rect(0f, 0f, it.widthPixels.toFloat(), it.heightPixels.toFloat()) }

    fun isSelected(tag: String): Boolean =
        see(tag).fetchSemanticsNode().config.getOrNull(SemanticsProperties.Selected) == true

    fun tagged(prefix: String): Map<String, Rect> {
        val matcher = SemanticsMatcher("a tag that starts with $prefix") {
            it.config.getOrNull(SemanticsProperties.TestTag)?.startsWith(prefix) == true
        }
        return compose.onAllNodes(matcher).fetchSemanticsNodes()
            .associate { it.config[SemanticsProperties.TestTag] to place(it) }
    }

    fun until(goal: String, seconds: Long = 15, isDone: () -> Boolean) = compose.waitUntil(goal, seconds * 1000, isDone)

    fun <T> rest(seconds: Int = 20, look: () -> T): T {
        var last = look()
        repeat(seconds * 2) {
            Thread.sleep(PAUSE * 2)
            compose.waitForIdle()
            val now = look()
            if (now == last) return now
            last = now
        }
        error("nothing came to rest, last $last")
    }

    fun words(tag: String): String = words(see(tag))

    fun words(node: SemanticsNodeInteraction): String {
        val found = node.fetchSemanticsNode().config
        val texts = found.getOrNull(SemanticsProperties.Text).orEmpty().map { it.text }
        return (texts + found.getOrNull(SemanticsProperties.ContentDescription).orEmpty()).joinToString(" ")
    }

    fun credits(): List<String> {
        reach("screenCredits.toggle")
        check(!has(hasTestTag("screenCredits.list"))) { "the credits are open before the tap" }
        tap("screenCredits.toggle")
        see("screenCredits.list")
        val line = SemanticsMatcher("a credit line") {
            it.config.getOrNull(SemanticsProperties.TestTag)?.startsWith("credit.") == true
        }
        val nodes = compose.onAllNodes(line)
        return nodes.fetchSemanticsNodes().indices.map { words(nodes[it]) }
    }

    fun grantLocation() {
        for (part in listOf(Manifest.permission.ACCESS_COARSE_LOCATION, Manifest.permission.ACCESS_FINE_LOCATION)) {
            tests.uiAutomation.grantRuntimePermission(app.packageName, part)
        }
    }

    fun allowLocation() {
        val permission = Manifest.permission.ACCESS_FINE_LOCATION
        if (app.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED) return
        answerLocation("permission_allow_foreground_only_button")
    }

    fun answerLocation(button: String) {
        val id = "com.android.permissioncontroller:id/$button"
        val end = System.currentTimeMillis() + WAIT
        while (System.currentTimeMillis() < end) {
            val node = tests.uiAutomation.rootInActiveWindow?.findAccessibilityNodeInfosByViewId(id)?.firstOrNull()
            if (node?.performAction(AccessibilityNodeInfo.ACTION_CLICK) == true) return
            Thread.sleep(PAUSE)
        }
        error("no location prompt with $button")
    }

    fun hasLightClock(): Boolean {
        var isDark = false
        checkNotNull(screen).onActivity { isDark = bars(it).isAppearanceLightStatusBars }
        return !isDark
    }

    private fun bars(activity: Activity) = WindowCompat.getInsetsController(activity.window, activity.window.decorView)

    fun readsDialog(text: String): AccessibilityNodeInfo {
        val end = System.currentTimeMillis() + WAIT
        while (System.currentTimeMillis() < end) {
            compose.waitForIdle()
            tests.uiAutomation.rootInActiveWindow?.findAccessibilityNodeInfosByText(text)?.firstOrNull()?.let {
                return it
            }
            Thread.sleep(PAUSE)
        }
        error("no dialog with $text")
    }

    fun pressDialog(button: String) = check(readsDialog(button).performAction(AccessibilityNodeInfo.ACTION_CLICK))

    fun leaves(): String {
        val end = System.currentTimeMillis() + WAIT
        while (System.currentTimeMillis() < end) {
            val front = tests.uiAutomation.rootInActiveWindow?.packageName?.toString()
            if (front != null && front != app.packageName) return front
            Thread.sleep(PAUSE)
        }
        error("the app never left the front")
    }

    fun picture(): Bitmap = checkNotNull(tests.uiAutomation.takeScreenshot()).copy(Bitmap.Config.ARGB_8888, false)

    fun shoot(name: String, settle: Long = 1_000) {
        repeat((settle / PAUSE).toInt()) {
            compose.waitForIdle()
            Thread.sleep(PAUSE)
        }
        val picture = checkNotNull(tests.uiAutomation.takeScreenshot())
        File(pictures, "$name.png").outputStream().use { picture.compress(Bitmap.CompressFormat.PNG, QUALITY, it) }
    }

    private companion object {
        const val CHOSEN = "onboarding.locationChosen"
        const val WAIT = 15_000L
        const val PAUSE = 200L
        const val QUALITY = 100
    }
}
