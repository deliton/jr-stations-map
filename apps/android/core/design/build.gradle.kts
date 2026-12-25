import com.android.build.api.variant.LibraryAndroidComponentsExtension

plugins {
    id("jr.android.library")
    id("jr.android.compose")
}

abstract class CopyFonts : DefaultTask() {
    @get:InputDirectory
    abstract val fonts: DirectoryProperty

    @get:OutputDirectory
    abstract val output: DirectoryProperty

    @TaskAction
    fun copy() {
        val folder = output.get().asFile.resolve("font")
        for (font in fonts.get().asFile.listFiles().orEmpty().filter { it.extension == "ttf" }) {
            val name = font.nameWithoutExtension.replace("-", "").replace(Regex("(?<=[a-z])(?=[A-Z])|(?<=JP)"), "_")
            font.copyTo(folder.resolve("${name.lowercase()}.ttf"), overwrite = true)
        }
    }
}

val copyFonts = tasks.register<CopyFonts>("copyFonts") {
    fonts = layout.settingsDirectory.dir(providers.gradleProperty("jr.fonts"))
}

android {
    namespace = "net.sakurabit.japanstationmap.core.design"
}

extensions.getByType<LibraryAndroidComponentsExtension>().onVariants { variant ->
    variant.sources.res?.addGeneratedSourceDirectory(copyFonts, CopyFonts::output)
}

dependencies {
    api(project(":core:data"))
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.core.ktx)
}
