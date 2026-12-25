plugins {
    id("jr.android.library")
    id("jr.android.compose")
}

android {
    namespace = "net.sakurabit.japanstationmap.feature.places"
}

dependencies {
    implementation(project(":core:design"))
    implementation(project(":core:location"))
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(libs.androidx.lifecycle.viewmodel.compose)
    testImplementation(testFixtures(project(":core:data")))
}
