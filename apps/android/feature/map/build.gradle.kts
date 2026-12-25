import com.android.build.api.variant.LibraryAndroidComponentsExtension

plugins {
    id("jr.android.library")
    id("jr.android.compose")
}

abstract class FillGlyphRanges : DefaultTask() {
    @get:InputDirectory
    @get:PathSensitive(PathSensitivity.RELATIVE)
    abstract val drawn: DirectoryProperty

    @get:OutputDirectory
    abstract val output: DirectoryProperty

    @TaskAction
    fun fill() {
        val folder = output.get().asFile
        folder.deleteRecursively()
        for (font in drawn.get().asFile.listFiles().orEmpty().filter { it.isDirectory }) {
            for (start in 0 until UNICODE step RANGE) {
                val name = "$start-${start + RANGE - 1}.pbf"
                if (font.resolve(name).exists()) continue
                val file = folder.resolve("map/fonts/${font.name}/$name")
                file.parentFile.mkdirs()
                file.writeBytes(byteArrayOf(NO_GLYPHS, 0))
            }
        }
    }

    private companion object {
        const val UNICODE = 65_536
        const val RANGE = 256
        const val NO_GLYPHS: Byte = 10
    }
}

val fillGlyphRanges = tasks.register<FillGlyphRanges>("fillGlyphRanges") {
    drawn = layout.projectDirectory.dir("src/main/assets/map/fonts")
}

android {
    namespace = "net.sakurabit.japanstationmap.feature.map"
    defaultConfig.testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
}

extensions.getByType<LibraryAndroidComponentsExtension>().onVariants { variant ->
    variant.sources.assets?.addGeneratedSourceDirectory(fillGlyphRanges, FillGlyphRanges::output)
}

roborazzi {
    @OptIn(com.github.takahirom.roborazzi.ExperimentalRoborazziApi::class)
    generateComposePreviewRobolectricTests {
        enable = false
    }
}

dependencies {
    implementation(project(":core:design"))
    implementation(project(":core:location"))
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(libs.maplibre.android)
    testImplementation(testFixtures(project(":core:data")))
    testRuntimeOnly(libs.khronos.opengl)
    androidTestImplementation(libs.androidx.test.junit)
    androidTestImplementation(libs.androidx.test.core)
    androidTestImplementation(libs.androidx.test.runner)
}
