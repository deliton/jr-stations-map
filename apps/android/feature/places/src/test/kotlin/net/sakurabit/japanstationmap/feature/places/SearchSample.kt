package net.sakurabit.japanstationmap.feature.places

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LineSample
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.PlaceSearchHit
import net.sakurabit.japanstationmap.core.data.SearchResults
import net.sakurabit.japanstationmap.core.data.StationSummary
import net.sakurabit.japanstationmap.core.location.UserFix

object SearchSample {
    val kyotoStation = StationSummary(
        id = "Q801046",
        name = LocalizedText("京都駅", "Kyōto Station"),
        reading = "きょうとえき",
        coordinate = Coordinate(34.985556, 135.758611),
        city = LocalizedText("京都市下京区", "Shimogyō-ku, Kyoto"),
    )

    private val tower = PlaceSearchHit(
        id = "Q1201304",
        category = "view",
        name = LocalizedText("京都タワー", "Kyoto Tower"),
        city = LocalizedText("京都市下京区", "Shimogyō-ku, Kyoto"),
        coordinate = Coordinate(34.98750, 135.75944),
    )

    val kyoto = SearchResults(
        query = "Kyo",
        stations = listOf(kyotoStation),
        lines = listOf(LineSample.kyotoLine),
        places = listOf(tower),
        stationLines = mapOf(
            kyotoStation.id to with(LineSample) { listOf(kyotoLine, biwakoLine, naraLine, tokaidoLine) },
        ),
    )

    val nearKyoto = UserFix(Coordinate(34.9893, 135.7586), accuracyMeters = 10.0)
}
