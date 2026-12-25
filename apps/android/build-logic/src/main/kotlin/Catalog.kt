import org.gradle.api.Project
import org.gradle.api.artifacts.VersionCatalog
import org.gradle.api.artifacts.VersionCatalogsExtension
import org.gradle.api.file.RegularFile
import org.gradle.api.provider.Provider
import org.gradle.kotlin.dsl.getByType

internal val Project.catalog: VersionCatalog
    get() = extensions.getByType<VersionCatalogsExtension>().named("libs")

internal fun VersionCatalog.number(name: String): Int = version(name).toInt()

internal fun VersionCatalog.version(name: String): String = findVersion(name).get().requiredVersion

internal val Project.sharedDatabase: Provider<RegularFile>
    get() = layout.settingsDirectory.file(providers.gradleProperty("jr.database"))
