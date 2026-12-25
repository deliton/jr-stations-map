package net.sakurabit.japanstationmap.feature.map

import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.MapPlaceRecord
import net.sakurabit.japanstationmap.core.data.StationLine
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.data.TownFact
import net.sakurabit.japanstationmap.core.data.TravelDistance
import net.sakurabit.japanstationmap.core.design.RailLine
import net.sakurabit.japanstationmap.core.design.TagSide
import net.sakurabit.japanstationmap.core.location.StationTrip

object MapSamples {
    val trip = StationTrip(TravelDistance.Meters(420.0), walkMinutes = 7)
    val fact = checkNotNull(TownFact.of(StationSample.town))
    val selection = MapSelection(StationSample.kyoto, fact)
    val nearby = MapSelection(StationSample.kyoto, fact = null, hasPlaces = true)
    val nearest = StationSheetState(nearby, trip, isNearest = true)
    val longName =
        sheet(LocalizedText("上越国際スキー場前駅", "Jōetsu International Skiing Ground Station"), listOf("上越線"))
    val manyLines =
        sheet(
            LocalizedText("東京駅", "Tokyo Station"),
            listOf(
                "京葉線",
                "東海道線",
                "宇都宮線",
                "横須賀・総武快速線",
                "中央線快速",
                "京浜東北線",
                "山手線",
                "東海道新幹線",
                "東北新幹線",
                "上越新幹線",
                "北陸新幹線",
            ),
            hasPlaces = true,
        )
    val toji = place("Q1046403", "temple", LocalizedText("東寺", "Tō-ji"), isLandmark = true)
    val places =
        listOf(
            toji,
            place("Q1013399", "castle", LocalizedText("元離宮二条城", "Nijō Castle"), isLandmark = true),
            place("Q714828", "shrine", LocalizedText("伏見稲荷大社", "Fushimi Inari")),
            place("Q795048", "garden", LocalizedText("渉成園", "Shōsei Garden")),
            place("Q147286", "museum", LocalizedText("京都国立博物館", "Kyoto National Museum")),
            place("osm:node/1", "food", LocalizedText("京都拉麺小路", "Kyoto Ramen Kōji")),
            place("Q1201304", "view", LocalizedText("京都タワー", "Kyoto Tower")),
        )
    private val stationLines =
        listOf(
            RailLine.of(LocalizedText("JR京都線", "JR Kyoto Line"), "1E88FF"),
            RailLine.of(LocalizedText("琵琶湖線", "Biwako Line"), "0FA394"),
            RailLine.of(LocalizedText("嵯峨野線", "Sagano Line"), "B04ADB"),
            RailLine.of(LocalizedText("奈良線", "Nara Line"), "E8452C"),
            RailLine.of(LocalizedText("東海道新幹線", "Tōkaidō Shinkansen"), "0B1220", isShinkansen = true),
        )

    fun hub(lines: Int): HubStamp {
        val station = StationSample.kyotoSummary
        val selected =
            SelectedStation(station.id, station.name.withoutStation, station.coordinate, stationLines.take(lines))
        return HubStamp(selected, labelIsAbove = false, tag = TagSide.Right)
    }

    private fun sheet(
        name: LocalizedText,
        lines: List<String>,
        hasPlaces: Boolean = false,
    ): MapSelection {
        val stops =
            lines.map { title ->
                val line = LocalizedText(title, title)
                StationLine(StationSample.line(title, line, "0072BC", listOf(line, line)), code = null)
            }
        val station = StationSample.summary("sample", name.japanese, name.english)
        return MapSelection(StationSample.bare.copy(summary = station, lines = stops), fact = null, hasPlaces)
    }

    private fun place(
        id: String,
        category: String,
        name: LocalizedText,
        isLandmark: Boolean = false,
    ) = MapPlaceRecord(id, category, name, Coordinate(34.98, 135.75), isLandmark, walkMinutes = 15)
}
