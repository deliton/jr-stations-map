import org.gradle.api.DefaultTask
import org.gradle.api.file.DirectoryProperty
import org.gradle.api.tasks.InputDirectory
import org.gradle.api.tasks.OutputDirectory
import org.gradle.api.tasks.PathSensitive
import org.gradle.api.tasks.PathSensitivity
import org.gradle.api.tasks.TaskAction
import org.gradle.work.DisableCachingByDefault

@DisableCachingByDefault(because = "Copying files is faster than the cache")
abstract class CopyFonts : DefaultTask() {
    @get:InputDirectory
    @get:PathSensitive(PathSensitivity.NAME_ONLY)
    abstract val fonts: DirectoryProperty

    @get:OutputDirectory
    abstract val output: DirectoryProperty

    @TaskAction
    fun copy() {
        val folder = output.dir("font").get().asFile
        folder.deleteRecursively()
        val sources = fonts.get().asFile.listFiles { file -> file.extension == "ttf" }.orEmpty()
        for (source in sources) source.copyTo(folder.resolve(resourceName(source.name)))
    }

    private fun resourceName(file: String): String = file
        .replace(Regex("(?<=[a-z])(?=[A-Z])"), "_")
        .replace("-", "_")
        .lowercase()
}
