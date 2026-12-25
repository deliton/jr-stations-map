package net.sakurabit.japanstationmap

import android.Manifest
import android.app.Instrumentation
import android.app.LocaleManager
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.os.Bundle
import android.os.LocaleList
import android.view.accessibility.AccessibilityNodeInfo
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
import androidx.test.core.app.ActivityScenario
import androidx.test.platform.app.InstrumentationRegistry
import java.io.File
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

    private val clean = object : ExternalResource() {
        override fun after() {
            close()
            speak("")
        }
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

    fun drawnPhotos() = quick().apply { putBoolean(LaunchOptions.DRAWN_PHOTOS, true) }

    fun quick() = Bundle().apply { putBoolean(LaunchOptions.SKIP_SPLASH, true) }

    private fun speak(language: String) {
        app.getSystemService(LocaleManager::class.java).applicationLocales = LocaleList.forLanguageTags(language)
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

    fun forgetLocation() {
        for (permission in listOf(
            Manifest.permission.ACCESS_FINE_LOCATION,
            Manifest.permission.ACCESS_COARSE_LOCATION
        )) {
            tests.uiAutomation.revokeRuntimePermission(app.packageName, permission)
        }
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

    fun shoot(name: String, settle: Long = 1_000) {
        compose.waitForIdle()
        Thread.sleep(settle)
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
