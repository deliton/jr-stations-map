import com.android.build.api.dsl.CommonExtension

plugins {
    id("org.jetbrains.kotlin.plugin.compose")
    id("io.github.takahirom.roborazzi")
}

extensions.configure<CommonExtension>("android") {
    buildFeatures.compose = true
}

dependencies {
    val bom = platform(catalog.findLibrary("compose-bom").get())
    "implementation"(bom)
    "implementation"(catalog.findBundle("compose").get())
    "debugImplementation"(bom)
    "debugImplementation"(catalog.findLibrary("compose-ui-tooling").get())
    "debugImplementation"(catalog.findLibrary("compose-ui-test-manifest").get())
    "testImplementation"(bom)
    "testImplementation"(catalog.findBundle("compose-test").get())
}

roborazzi {
    outputDir = layout.projectDirectory.dir("src/test/snapshots")
    compare {
        outputDir = layout.buildDirectory.dir("reports/snapshots")
    }
    @OptIn(com.github.takahirom.roborazzi.ExperimentalRoborazziApi::class)
    generateComposePreviewRobolectricTests {
        enable = true
        includePrivatePreviews = true
        packages = listOf("net.sakurabit.japanstationmap")
        robolectricConfig = mapOf("sdk" to "[36]", "qualifiers" to "\"w375dp-h812dp-xxhdpi\"")
    }
}
