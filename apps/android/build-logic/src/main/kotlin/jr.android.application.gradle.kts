plugins {
    id("com.android.application")
    id("jr.android")
}

android {
    defaultConfig.targetSdk = catalog.number("targetSdk")
}
