plugins {
    id("jr.android.library")
    id("jr.android.compose")
}

android {
    namespace = "net.sakurabit.japanstationmap.feature.places"
    testFixtures.enable = true
}

dependencies {
    implementation(project(":core:design"))
    implementation(project(":core:location"))
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(libs.androidx.lifecycle.viewmodel.compose)
    testFixturesApi(project(":core:data"))
    testFixturesImplementation(platform(libs.compose.bom))
    testFixturesImplementation(libs.compose.ui)
    testImplementation(testFixtures(project(":core:data")))
}
