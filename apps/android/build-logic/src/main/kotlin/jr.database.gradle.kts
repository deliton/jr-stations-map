import com.android.build.api.variant.LibraryAndroidComponentsExtension

val copyDatabase = tasks.register<CopyDatabase>("copyDatabase") {
    database = sharedDatabase
}

extensions.getByType<LibraryAndroidComponentsExtension>().onVariants { variant ->
    variant.sources.assets?.addGeneratedSourceDirectory(copyDatabase, CopyDatabase::output)
}
