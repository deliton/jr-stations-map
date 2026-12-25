pluginManagement {
    includeBuild("build-logic")
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode = RepositoriesMode.FAIL_ON_PROJECT_REPOS
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "japan-station-map"

include(":app")
include(":core:data")
include(":core:design")
include(":core:location")
include(":feature:map")
include(":feature:station")
include(":feature:places")
