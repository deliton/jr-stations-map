package net.sakurabit.japanstationmap.feature.places

import android.util.Size
import net.sakurabit.japanstationmap.core.data.Coordinate
import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.Photo
import net.sakurabit.japanstationmap.core.data.PlaceDetail
import net.sakurabit.japanstationmap.core.data.PlaceStation
import net.sakurabit.japanstationmap.core.data.StationSample
import net.sakurabit.japanstationmap.core.data.TextSource

object PlaceSample {
    val photos = listOf(
        photo(1, LocalizedText("五重塔", "Five-story pagoda")),
        photo(2, LocalizedText("金堂", "Kondō")),
        photo(3, LocalizedText("講堂", "Kōdō")),
        photo(4, null),
        photo(5, LocalizedText("弘法市", "Market day")),
    )

    val history = LocalizedText(
        japanese = "東寺は796年、平安京の羅城門の東に官寺として創建された。\n\n" +
            "823年に嵯峨天皇が空海に与え、真言宗の根本道場となった。\n\n" +
            "五重塔は1644年に徳川家光の寄進で再建され、高さ約55mは木造の塔として日本一である。",
        english = "Tō-ji was founded in 796 as a state temple east of Rajōmon, the southern gate of Heian-kyō.\n\n" +
            "In 823 Emperor Saga entrusted it to Kūkai, and it became the center of Shingon Buddhism.\n\n" +
            "The five-story pagoda was rebuilt in 1644 with funds from Tokugawa Iemitsu. " +
            "At about 55 m it is the tallest wooden pagoda in Japan.",
    )

    private val source = TextSource(
        id = "S1",
        title = "東寺",
        url = "https://ja.wikipedia.org/wiki/%E6%9D%B1%E5%AF%BA",
        historyUrl = null,
        license = "CC BY-SA 4.0",
        licenseUrl = "https://creativecommons.org/licenses/by-sa/4.0/",
        notice = LocalizedText(
            "ウィキペディア日本語版の記事をもとに要約しています。",
            "Summarized from the Japanese Wikipedia article.",
        ),
    )

    private val walk = PlaceStation(StationSample.kyotoSummary, walkMinutes = 15)

    val place = PlaceDetail(
        id = "Q1046403",
        category = "temple",
        name = LocalizedText("東寺", "Tō-ji"),
        formalName = "教王護国寺",
        city = LocalizedText("京都市南区", "Minami-ku, Kyoto"),
        coordinate = Coordinate(34.9806, 135.7478),
        founded = "796",
        heightMeters = 54.8,
        heritage = "world_heritage",
        summary = LocalizedText("京都市南区にある仏教寺院", "Buddhist temple in Kyoto"),
        history = history,
        notes = LocalizedText(
            "毎月21日、空海の命日にちなむ弘法市が開かれる。",
            "Kōbō-ichi flea market on the 21st of every month, marking the day of Kūkai’s death.",
        ),
        website = "https://toji.or.jp/",
        dataSource = "wikidata",
        photos = photos,
        stations = listOf(walk),
        sources = listOf(source),
    )

    val toji = PlaceContent(
        place,
        listOf(PlaceStationItem(walk, listOf(StationSample.kyotoLine, StationSample.naraLine))),
    )

    val bare = PlaceContent(bare(PlaceKey("Q1", "food"), LocalizedText("京都拉麺小路", "Kyoto Ramen Kōji")), emptyList())

    val fivePhotosAndALongName: PlaceContent
        get() {
            val name = LocalizedText("広島県立歴史博物館", "Hiroshima Prefectural Museum of History")
            val place = bare(PlaceKey("Q5771293", "museum"), name).copy(
                city = LocalizedText("福山市", "Fukuyama"),
                founded = "1989",
                summary = LocalizedText(
                    "広島県福山市の福山城公園にある博物館",
                    "Museum in the park of Fukuyama Castle",
                ),
                website = place.website,
                dataSource = null,
                photos = drawn(mixed.take(5)),
            )
            return PlaceContent(place, emptyList())
        }

    val mixed: List<Size> = with(DrawnPhoto) { listOf(landscape, tall, wide, landscape, tall, wide, landscape, tall) }

    fun drawn(sizes: List<Size>): List<Photo> = sizes.mapIndexed { index, size ->
        Photo(
            id = "Drawn-$index.png",
            caption = null,
            url = DrawnPhoto.url(size),
            largeUrl = null,
            width = size.width,
            height = size.height,
            author = "Japan Station Map",
            license = "CC0",
            sourceUrl = null,
        )
    }

    data class PlaceKey(val id: String, val category: String)

    fun bare(key: PlaceKey, name: LocalizedText): PlaceDetail = PlaceDetail(
        id = key.id,
        category = key.category,
        name = name,
        formalName = null,
        city = null,
        coordinate = Coordinate(34.9858, 135.7588),
        founded = null,
        heightMeters = null,
        heritage = null,
        summary = null,
        history = null,
        notes = null,
        website = null,
        dataSource = "openstreetmap",
    )

    private fun photo(index: Int, caption: LocalizedText?): Photo = Photo(
        id = "Toji-$index.jpg",
        caption = caption,
        url = "file:///dev/null/toji-$index.jpg",
        largeUrl = null,
        width = 960,
        height = 720,
        author = "Wikimedia Commons user ${(index + 1) / 2}",
        license = "CC BY-SA 4.0",
        sourceUrl = null,
    )
}
