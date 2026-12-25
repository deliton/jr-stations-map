plugins {
    id("jr.android.application")
    id("jr.android.compose")
}

android {
    namespace = "net.sakurabit.japanstationmap"
    defaultConfig {
        applicationId = "net.sakurabit.japanstationmap"
        versionCode = 1
        versionName = "1.0"
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }
    bundle {
        language {
            enableSplit = false
        }
    }
}

dependencies {
    implementation(project(":core:data"))
    implementation(project(":core:design"))
    implementation(project(":core:location"))
    implementation(project(":feature:map"))
    implementation(project(":feature:places"))
    implementation(project(":feature:station"))
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(libs.androidx.lifecycle.viewmodel.compose)
    testImplementation(testFixtures(project(":core:data")))
    testImplementation(testFixtures(project(":feature:places")))
    testImplementation(libs.maplibre.android)
    testRuntimeOnly(libs.khronos.opengl)
    androidTestImplementation(platform(libs.compose.bom))
    androidTestImplementation(libs.androidx.test.core)
    androidTestImplementation(libs.androidx.test.junit)
    androidTestImplementation(libs.androidx.test.runner)
    androidTestImplementation(libs.compose.ui.test.junit4)
}
