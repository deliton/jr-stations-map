plugins {
    id("jr.android.library")
    id("jr.android.compose")
}

android {
    namespace = "net.sakurabit.japanstationmap.feature.station"
}

dependencies {
    api(project(":core:design"))
    implementation(libs.androidx.core.ktx)
    testImplementation(testFixtures(project(":core:data")))
}
