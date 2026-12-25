plugins {
    id("jr.android.library")
    id("jr.android.compose")
}

android {
    namespace = "net.sakurabit.japanstationmap.core.design"
}

val copyFonts =
    tasks.register<CopyFonts>("copyFonts") {
        fonts = layout.settingsDirectory.dir(providers.gradleProperty("jr.fonts"))
    }

androidComponents.onVariants { variant ->
    variant.sources.res?.addGeneratedSourceDirectory(copyFonts, CopyFonts::output)
}

roborazzi {
    @OptIn(com.github.takahirom.roborazzi.ExperimentalRoborazziApi::class)
    generateComposePreviewRobolectricTests {
        enable = false
    }
}

dependencies {
    api(project(":core:data"))
    implementation(libs.androidx.core.ktx)
}
