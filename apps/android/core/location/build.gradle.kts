plugins {
    id("jr.android.library")
}

android {
    namespace = "net.sakurabit.japanstationmap.core.location"
}

dependencies {
    api(project(":core:data"))
    implementation(libs.androidx.core.ktx)
    implementation(libs.kotlinx.coroutines.android)
}
