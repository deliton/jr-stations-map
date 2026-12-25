plugins {
    id("com.diffplug.spotless")
    id("org.jetbrains.kotlinx.kover")
}

spotless {
    val ktlintVersion = catalog.version("ktlint")
    val composeRules = "io.nlopez.compose.rules:ktlint:${catalog.version("composeRules")}"
    kotlin {
        target("**/src/**/*.kt")
        targetExclude("**/build/**")
        ktlint(ktlintVersion).setEditorConfigPath(file(".editorconfig")).customRuleSets(listOf(composeRules))
    }
    kotlinGradle {
        target("**/*.gradle.kts")
        targetExclude("**/build/**")
        ktlint(ktlintVersion).setEditorConfigPath(file(".editorconfig"))
    }
}

kover {
    currentProject {
        createVariant("checked") {}
    }
    reports {
        filters {
            excludes {
                annotatedBy("androidx.compose.ui.tooling.preview.Preview")
                classes("*ComposableSingletons*", "*.BuildConfig", "*.R", "*.R\$*")
            }
        }
    }
}
