plugins {
    id("jr.android.library")
    id("jr.database")
}

android {
    namespace = "net.sakurabit.japanstationmap.core.data"
}

dependencies {
    implementation(libs.androidx.core.ktx)
    implementation(libs.kotlinx.coroutines.android)
}
