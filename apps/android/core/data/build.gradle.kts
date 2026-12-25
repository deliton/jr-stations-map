import java.security.MessageDigest

plugins {
    id("jr.android.library")
    id("jr.database")
}

abstract class NameDatabaseVersion : DefaultTask() {
    @get:InputFile
    @get:PathSensitive(PathSensitivity.NAME_ONLY)
    abstract val database: RegularFileProperty

    @get:OutputDirectory
    abstract val output: DirectoryProperty

    @TaskAction
    fun name() {
        val source = database.get().asFile
        val digest = MessageDigest.getInstance("SHA-256").digest(source.readBytes())
        val version = digest.take(8).joinToString("") { "%02x".format(it) }
        output.file("${source.nameWithoutExtension}.version").get().asFile.writeText(version)
    }
}

val nameDatabaseVersion = tasks.register<NameDatabaseVersion>("nameDatabaseVersion") {
    database = layout.settingsDirectory.file(providers.gradleProperty("jr.database"))
}

android {
    namespace = "net.sakurabit.japanstationmap.core.data"
    testFixtures.enable = true
    defaultConfig.testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
}

androidComponents.onVariants { variant ->
    variant.sources.assets?.addGeneratedSourceDirectory(nameDatabaseVersion, NameDatabaseVersion::output)
}

configurations.matching { it.name.endsWith("UnitTestRuntimeClasspath") }.configureEach {
    resolutionStrategy.dependencySubstitution {
        substitute(module("androidx.sqlite:sqlite-bundled"))
            .using(module(libs.androidx.sqlite.bundled.jvm.get().toString()))
    }
}

dependencies {
    api(libs.kotlinx.coroutines.android)
    implementation(libs.androidx.sqlite.bundled)
    implementation(libs.kotlinx.serialization.json)
    testImplementation(testFixtures(project(":core:data")))
    testImplementation(libs.icu4j)
    androidTestImplementation(libs.androidx.test.junit)
    androidTestImplementation("androidx.test:runner:1.7.0")
    androidTestImplementation("androidx.test:core:1.7.0")
}
