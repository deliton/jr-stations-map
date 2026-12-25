import com.android.build.api.dsl.CommonExtension
import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import org.jetbrains.kotlin.gradle.dsl.KotlinAndroidProjectExtension

plugins {
    id("org.jetbrains.kotlinx.kover")
}

pluginManager.withPlugin("com.android.base") {
    extensions.configure<CommonExtension>("android") {
        compileSdk {
            version = release(catalog.number("compileSdk")) { minorApiLevel = catalog.number("compileSdkMinor") }
        }
        defaultConfig.minSdk = catalog.number("minSdk")
        compileOptions.sourceCompatibility = JavaVersion.toVersion(catalog.version("jvmTarget"))
        compileOptions.targetCompatibility = JavaVersion.toVersion(catalog.version("jvmTarget"))
        testOptions.unitTests.isIncludeAndroidResources = true
        testOptions.unitTests.all { test ->
            test.failOnNoDiscoveredTests = layout.projectDirectory.dir("src/test/kotlin").asFile.exists()
            test.inputs.file(sharedDatabase).withPathSensitivity(PathSensitivity.NAME_ONLY)
            test.systemProperty("jr.database", sharedDatabase.get().asFile.canonicalPath)
            test.systemProperty("jr.repository", layout.settingsDirectory.dir("../..").asFile.canonicalPath)
            test.systemProperty("robolectric.graphicsMode", "NATIVE")
            test.systemProperty("robolectric.pixelCopyRenderMode", "hardware")
        }
        lint.warningsAsErrors = true
        lint.abortOnError = true
        lint.checkDependencies = false
        lint.disable += setOf("AndroidGradlePluginVersion", "GradleDependency", "NewerVersionAvailable", "OldTargetApi")
    }
    extensions.configure<KotlinAndroidProjectExtension>("kotlin") {
        compilerOptions {
            jvmTarget = JvmTarget.fromTarget(catalog.version("jvmTarget"))
            allWarningsAsErrors = true
        }
    }
}

configurations.matching { it.name.endsWith("UnitTestRuntimeClasspath") }.configureEach {
    resolutionStrategy.dependencySubstitution {
        substitute(module("androidx.sqlite:sqlite-bundled"))
            .using(module(catalog.findLibrary("androidx-sqlite-bundled-jvm").get().get().toString()))
    }
}

dependencies {
    "testImplementation"(catalog.findBundle("unit-test").get())
}

kover {
    currentProject {
        createVariant("checked") {
            add("debug")
        }
    }
}
