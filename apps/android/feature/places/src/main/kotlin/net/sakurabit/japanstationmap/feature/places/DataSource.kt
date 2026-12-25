package net.sakurabit.japanstationmap.feature.places

import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.design.KeyValue

private val wikidata = LocalizedText("ウィキデータの投稿者、CC0 1.0", "Wikidata contributors, CC0 1.0")

private fun landInformation(data: String): LocalizedText {
    val name = "「国土数値情報（$data）」（国土交通省）"
    return LocalizedText("${name}を加工、CC BY 4.0", "$name, CC BY 4.0, processed")
}

enum class DataSource(val subject: LocalizedText, val source: LocalizedText) {
    Stations(LocalizedText("駅のデータ", "Station data"), wikidata),
    Places(LocalizedText("場所のデータ", "Places"), wikidata),
    OpenStreetMap(
        LocalizedText("場所のデータ（OSM）", "Places (OSM)"),
        LocalizedText(
            "© OpenStreetMap contributors、ODbL 1.0、https://www.openstreetmap.org/copyright",
            "© OpenStreetMap contributors, ODbL 1.0, https://www.openstreetmap.org/copyright",
        ),
    ),
    Photos(
        LocalizedText("写真", "Photos"),
        LocalizedText(
            "ウィキメディア・コモンズ。作者とライセンスは各画面の「出典」にあります",
            "Wikimedia Commons, author and license in the Credits of each screen",
        ),
    ),
    Texts(
        LocalizedText("駅と町の文章", "Station and town texts"),
        LocalizedText(
            "日本語版ウィキペディアの記事の要約、CC BY-SA 4.0。記事名は各画面の「出典」にあります",
            "Summaries of Japanese Wikipedia articles, translated, CC BY-SA 4.0, articles named in the " +
                "Credits of each screen",
        ),
    ),
    LineShapes(LocalizedText("路線の形", "Line shapes"), landInformation("鉄道データ")),
    Municipalities(LocalizedText("都道府県と市区町村", "Prefectures and cities"), landInformation("行政区域データ")),
    BaseMap(
        LocalizedText("背景の地図", "Base map"),
        LocalizedText(
            "OpenFreeMap、© OpenMapTiles、CC BY 4.0、データ © OpenStreetMap contributors、ODbL 1.0。" +
                "表示はMapLibre Native、BSD 2-Clause",
            "OpenFreeMap, © OpenMapTiles, CC BY 4.0, data © OpenStreetMap contributors, ODbL 1.0. " +
                "Drawn by MapLibre Native, BSD 2-Clause",
        ),
    ),
    ;

    val credit: KeyValue get() = KeyValue(subject, source)
}
