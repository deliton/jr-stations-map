plugins {
    id("jr.root")
}

dependencies {
    kover(project(":app"))
    kover(project(":core:data"))
    kover(project(":core:design"))
    kover(project(":core:location"))
    kover(project(":feature:map"))
    kover(project(":feature:station"))
    kover(project(":feature:places"))
}
