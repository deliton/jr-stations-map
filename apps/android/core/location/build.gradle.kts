plugins {
    id("jr.android.library")
    id("org.jetbrains.kotlin.plugin.compose")
}

android {
    namespace = "net.sakurabit.japanstationmap.core.location"
}

dependencies {
    api(project(":core:data"))
    implementation(platform(libs.compose.bom))
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(libs.compose.ui)
    implementation(libs.kotlinx.coroutines.android)
}
