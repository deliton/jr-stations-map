plugins {
    id("jr.android.library")
    id("jr.android.compose")
}

android {
    namespace = "net.sakurabit.japanstationmap.core.design"
}

dependencies {
    api(project(":core:data"))
}
