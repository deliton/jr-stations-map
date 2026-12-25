package net.sakurabit.japanstationmap.core.data

import android.content.Context
import android.util.Log
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import java.io.File
import kotlinx.coroutines.runBlocking
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class FirstStartLab {
    private val context = ApplicationProvider.getApplicationContext<Context>()

    private inline fun <Value> timed(name: String, action: () -> Value): Value {
        val start = System.nanoTime()
        val value = action()
        Log.i("StationLab", "$name: ${(System.nanoTime() - start) / 1_000_000.0} ms")
        return value
    }

    @Test
    fun measure() = runBlocking {
        repeat(5) { round ->
            File(context.noBackupFilesDir, "jr-stations").deleteRecursively()
            val stations = BundledStations(context)
            val file = timed("$round copy") { stations.file() }
            Log.i("StationLab", "$round bytes: ${file.length()}")
            timed("$round second start, file") { BundledStations(context).file() }
            val library = timed("$round open") { stations.library() }
            timed("$round dataset") { library.dataset() }
            timed("$round nearest") { library.nearestStations(Coordinate(34.9858, 135.7588), 1) }
            timed("$round station") { library.station("Q801046") }
            timed("$round history") { library.history("Q801046") }
            timed("$round places") { library.places("Q801046") }
            timed("$round line") { library.line("Q1190152-jr-west") }
            timed("$round search kyoto") { library.search("kyoto") }
            timed("$round search 京都") { library.search("京都") }
            val tokyo = StationArea(MapRegion(Coordinate(35.68, 139.76), 0.5, 0.5))
            timed("$round places of central Tokyo") {
                library.mapPlaces(PinLayer.History, tokyo, 120)
                library.mapPlaces(PinLayer.Sights, tokyo, 120)
            }
            val map = stations.map()
            timed("$round stations") { map.stations(StationLanguage.Japanese) }
            timed("$round tracks of Tokyo") { map.linePaths(LineDetail.Close, tokyo) }
            val japan = StationArea(MapRegion(Coordinate(36.0, 137.0), 22.0, 22.0))
            timed("$round tracks of Japan") { map.linePaths(LineDetail.Overview, japan) }
            library.close()
            map.close()
        }
    }
}
