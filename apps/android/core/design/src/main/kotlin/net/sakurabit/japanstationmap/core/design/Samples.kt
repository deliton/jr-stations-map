package net.sakurabit.japanstationmap.core.design

import androidx.compose.runtime.Composable
import androidx.compose.ui.res.stringResource
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.Photo
import net.sakurabit.japanstationmap.core.data.PinLayer
import net.sakurabit.japanstationmap.core.data.PlaceCategory
import net.sakurabit.japanstationmap.core.data.TextSource
import net.sakurabit.japanstationmap.core.data.TravelDistance
import net.sakurabit.japanstationmap.core.data.YearSpan

object LineSamples {
    val kyoto = RailLine.of(LocalizedText("京都線", "Kyoto Line"), "1E88FF")
    val biwako = RailLine.of(LocalizedText("琵琶湖線", "Biwako Line"), "0FA394")
    val sagano = RailLine.of(LocalizedText("嵯峨野線", "Sagano Line"), "B04ADB")
    val nara = RailLine.of(LocalizedText("奈良線", "Nara Line"), "E8452C")
    val shinkansen =
        RailLine.of(LocalizedText("東海道新幹線", "Tōkaidō Shinkansen"), "0B1220", isShinkansen = true)
    val kyotoStation = listOf(kyoto, biwako, sagano, nara, shinkansen)

    val list =
        listOf(
            ListItem(LocalizedText("JR京都線", "JR Kyoto Line"), LocalizedText("大阪・神戸方面", "To Osaka and Kobe"), kyoto),
            ListItem(
                title = LocalizedText("嵯峨野線", "Sagano Line"),
                subtitle = LocalizedText("二条・嵯峨嵐山方面", "To Nijō and Saga-Arashiyama"),
                line = sagano
            ),
            ListItem(
                title = LocalizedText("奈良線", "Nara Line"),
                subtitle = LocalizedText("稲荷・宇治・奈良方面", "To Inari, Uji and Nara"),
                line = nara
            )
        )

    val note =
        LocalizedText(
            japanese = "この駅では近鉄京都線と地下鉄烏丸線にも乗り換えできます。",
            english = "Also at this station: Kintetsu Kyoto Line and the Karasuma subway line."
        )

    val nearestStation =
        NearestStation(
            name = LocalizedText("京都", "Kyoto"),
            distance = TravelDistance.Meters(420.0),
            walkMinutes = 6,
            lines = listOf(kyoto, sagano, nara, shinkansen)
        )
}

object PlaceSamples {
    val toji = MapPlace(LocalizedText("東寺", "Tō-ji"), JRIcons.Pagoda, PinLayer.History)
    val honganji = MapPlace(LocalizedText("東本願寺", "Higashi Hongan-ji"), JRIcons.Temple, PinLayer.History)
    val kyotoTower = MapPlace(LocalizedText("京都タワー", "Kyoto Tower"), JRIcons.Tower, PinLayer.Sights)
    val railwayMuseum =
        MapPlace(LocalizedText("京都鉄道博物館", "Kyoto Railway Museum"), JRIcons.Train, PinLayer.Sights)
    val fushimiInari = MapPlace(LocalizedText("伏見稲荷大社", "Fushimi Inari"), JRIcons.ToriiAlt, PinLayer.Sights)
    val aroundKyoto = listOf(toji, honganji, kyotoTower, railwayMuseum, fushimiInari)

    val nearKyoto =
        listOf(
            Place("Q1201304", kyotoTower.name, PlaceCategory.View, listOf(TravelDistance.Walk(1))),
            Place(
                id = "ramen-koji",
                name = LocalizedText("京都拉麺小路", "Kyoto Ramen Kōji"),
                category = PlaceCategory.Food,
                distances = listOf(TravelDistance.InStation)
            ),
            Place("Q910281", honganji.name, PlaceCategory.Temple, listOf(TravelDistance.Walk(7))),
            Place("Q24014029", railwayMuseum.name, PlaceCategory.Museum, listOf(TravelDistance.Stops(1)))
        )

    val facts =
        listOf(
            KeyValue(
                key = LocalizedText("縁日", "Market"),
                value =
                    LocalizedText(
                        japanese = "毎月21日、空海の命日にちなむ弘法市（のみの市）が開かれる。",
                        english = "Kōbō-ichi flea market on the 21st of every month, marking the day of Kūkai’s death."
                    )
            ),
            KeyValue(LocalizedText("拝観時間", "Hours"), LocalizedText("[拝観時間]", "[OPENING HOURS]")),
            KeyValue(
                key = LocalizedText("アクセス", "Getting there"),
                value =
                    LocalizedText(
                        japanese = "京都駅八条口から南西へ徒歩約15分。",
                        english = "About 15 min walk south-west from Kyoto Station’s Hachijō exit."
                    )
            )
        )

    val unesco =
        LocalizedText(
            japanese = "東寺は1994年、「古都京都の文化財」の一つとして世界遺産に登録された。",
            english =
                "Tō-ji was listed as a World Heritage Site in 1994, " +
                    "as part of the Historic Monuments of Ancient Kyoto."
        )

    val thumbs =
        listOf(
            PhotoThumb(LocalizedText("吹き抜け", "Atrium"), JRIcons.Atrium),
            PhotoThumb(LocalizedText("大階段", "Staircase"), JRIcons.Staircase),
            PhotoThumb(LocalizedText("ホーム", "Platforms"), JRIcons.Platforms),
            PhotoThumb(LocalizedText("夜景", "Night view"), JRIcons.Moon)
        )
}

object TitleSamples {
    val station =
        TitleBlockText(
            eyebrow = LocalizedText("京都市 · 下京区", "Kyoto · Shimogyō-ku"),
            name = LocalizedText("京都駅", "Kyoto"),
            subtitle = LocalizedText("きょうとえき · JR西日本・JR東海", "Kyōto-eki · JR West and JR Central")
        )
    val place =
        TitleBlockText(
            eyebrow = LocalizedText("寺院 · ユネスコ世界遺産", "Temple · UNESCO World Heritage"),
            name = LocalizedText("東寺", "Tō-ji"),
            subtitle = LocalizedText("正式名称は教王護国寺 · 京都市南区", "Formally Kyō-ō-gokoku-ji · Minami-ku, Kyoto")
        )
}

object StatSamples {
    @Composable
    fun opened(): Stat = Stat("opened", stringResource(R.string.design_opened), StatValue.Year(YearSpan(1877)))

    @Composable
    fun kyoto(): List<Stat> = listOf(
        opened(),
        Stat("building", stringResource(R.string.design_building), StatValue.Year(YearSpan(1997))),
        Stat("jr-lines", stringResource(R.string.design_jr_lines), StatValue.Count(5))
    )
}

object SearchSamples {
    private val stations =
        listOf(
            SearchResult(
                id = "京都",
                name = LocalizedText("京都", "Kyoto"),
                meta =
                    LocalizedText(
                        japanese = "京都 · 琵琶湖 · 嵯峨野 · 奈良 · 新幹線",
                        english = "Kyoto · Biwako · Sagano · Nara · Shinkansen"
                    ),
                tile = SearchTile.Station,
                lines = LineSamples.kyotoStation,
                trailing = TravelDistance.Meters(420.0)
            ),
            SearchResult(
                id = "東京",
                name = LocalizedText("東京", "Tokyo"),
                meta = LocalizedText("東海道新幹線 · ほか多数の路線", "Tōkaidō Shinkansen · many lines"),
                tile = SearchTile.Station,
                lines = listOf(LineSamples.shinkansen),
                trailing = TravelDistance.RoughKilometers(370.0)
            )
        )

    private val lines =
        listOf(
            SearchResult(
                id = "JR京都線",
                name = LocalizedText("JR京都線", "Kyoto Line"),
                meta = LocalizedText("京都 → 大阪", "Kyoto → Osaka"),
                tile = SearchTile.Line(LineSamples.kyoto)
            )
        )

    private val places =
        listOf(
            SearchResult(
                id = "京都タワー",
                name = LocalizedText("京都タワー", "Kyoto Tower"),
                meta = LocalizedText("展望 · 下京区", "View · Shimogyō"),
                tile = SearchTile.Place(JRIcons.Tower, PinLayer.Sights),
                trailing = TravelDistance.Walk(1)
            )
        )

    @Composable
    fun kyoto(): List<SearchGroup> = listOf(
        SearchGroup("stations", stringResource(R.string.design_layer_stations), stations),
        SearchGroup("lines", stringResource(R.string.design_lines), lines),
        SearchGroup("places", stringResource(R.string.design_places), places)
    )
}

object CreditSamples {
    private const val LICENSE = "CC BY-SA 4.0"
    private const val LICENSE_PAGE = "https://creativecommons.org/licenses/by-sa/4.0/deed.ja"

    val photo =
        Photo(
            id = "Kyoto_Station_2019.jpg",
            caption = null,
            url = "file:///dev/null",
            largeUrl = null,
            width = 960,
            height = 640,
            author = "Wikimedia Commons user",
            license = LICENSE,
            sourceUrl = "https://commons.wikimedia.org/wiki/File:Kyoto_Station_2019.jpg"
        )

    val ward = article("S2", "下京区", "%E4%B8%8B%E4%BA%AC%E5%8C%BA")
    val station = article("S1", "京都駅", "%E4%BA%AC%E9%83%BD%E9%A7%85")

    val all =
        ScreenCredits.of(
            photos = listOf(photo, photo),
            sources = listOf(ward, ward, station),
            openStreetMap = true
        )

    private val stationPage = ScreenCredits.of(sources = listOf(station, ward))
    private val placePage =
        ScreenCredits.of(
            photos = (1..3).map { photo.copy(author = "Wikimedia Commons user $it", sourceUrl = null) },
            sources = listOf(article("S3", "東寺", "%E6%9D%B1%E5%AF%BA"))
        )

    val screens
        get() =
            listOf(
                stationPage,
                stationPage,
                ScreenCredits.of(openStreetMap = true),
                placePage,
                ScreenCredits.of(lineShapes = true)
            )

    private fun article(id: String, title: String, path: String): TextSource = TextSource(
        id = id,
        title = title,
        url = "https://ja.wikipedia.org/wiki/$path",
        historyUrl = null,
        license = LICENSE,
        licenseUrl = LICENSE_PAGE,
        notice = LocalizedText("", "")
    )
}
