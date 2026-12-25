package net.sakurabit.japanstationmap.core.design

import net.sakurabit.japanstationmap.core.data.LocalizedText
import net.sakurabit.japanstationmap.core.data.YearSpan

object HistorySamples {
    val kyoto =
        listOf(
            TimelineEvent(
                years = YearSpan(794),
                text =
                    LocalizedText(
                        japanese = "桓武天皇が平安京に都を移す。都は碁盤の目のような街路で区切られた。",
                        english = "Emperor Kanmu moves the capital to Heian-kyō, laid out on a grid of streets.",
                    ),
            ),
            TimelineEvent(
                years = YearSpan(796),
                text =
                    LocalizedText(
                        japanese = "都を守る二つの官寺の一つとして、南の正門のそばに東寺が創建される。",
                        english = 
                            "Tō-ji is founded beside the southern gate as one of two state temples " +
                                "guarding the capital.",
                    ),
            ),
            TimelineEvent(
                years = YearSpan(1467, 1477),
                text =
                    LocalizedText(
                        japanese = "応仁の乱で市街の大部分が焼ける。",
                        english = "The Ōnin War burns large parts of the city.",
                    ),
            ),
            TimelineEvent(
                years = YearSpan(1591),
                text =
                    LocalizedText(
                        japanese = "豊臣秀吉から与えられた土地に、西本願寺が現在の場所へ移る。",
                        english = "Nishi Hongan-ji moves to its current site on land granted by Toyotomi Hideyoshi.",
                    ),
            ),
            TimelineEvent(
                years = YearSpan(1602),
                text =
                    LocalizedText(
                        japanese = "徳川家康が本願寺を東西に分け、東側に東本願寺が開かれる。",
                        english = 
                            "Tokugawa Ieyasu splits the Hongan-ji, and Higashi Hongan-ji is " +
                                "founded to the east.",
                    ),
            ),
            TimelineEvent(
                years = YearSpan(1877),
                text =
                    LocalizedText(
                        japanese = "京都・神戸間の鉄道が開通し、京都駅が開業する。",
                        english = "The railway between Kyoto and Kobe opens, and Kyoto Station with it.",
                    ),
            ),
            TimelineEvent(
                years = YearSpan(1964),
                text =
                    LocalizedText(
                        japanese = "東海道新幹線が開業し、京都タワーも完成する。",
                        english = "The Tōkaidō Shinkansen and Kyoto Tower both open.",
                    ),
            ),
            TimelineEvent(
                years = YearSpan(1994),
                text =
                    LocalizedText(
                        japanese = "東寺と西本願寺が「古都京都の文化財」としてユネスコの世界遺産に登録される。",
                        english = 
                            "Tō-ji and Nishi Hongan-ji are listed by UNESCO among the Historic " +
                                "Monuments of Ancient Kyoto.",
                    ),
            ),
        )

    val today =
        LocalizedText(
            japanese = "現在の京都駅ビルは原広司の設計で、1997年に開業した。このタイムラインの寺院は、どれも駅から歩いて行ける距離にある。",
            english = 
                "Kyoto Station's current building, designed by Hiroshi Hara, opened in 1997. The " +
                    "temples on this timeline are all within walking distance of its gates.",
        )

    val timeline = HistoryMoments(past = kyoto, present = PresentMoment.Today(today))

    val latest =
        HistoryMoments(
            past = kyoto.take(2),
            present = PresentMoment.Latest(kyoto[6]),
            upcoming =
                listOf(
                    TimelineEvent(
                        years = YearSpan(2031),
                        text = LocalizedText("新しい改札口が開く予定。", "A new ticket gate is planned to open."),
                    ),
                ),
        )

    val glossary =
        listOf(
            GlossaryTerm(
                term = LocalizedText("平安京", "Heian-kyō"),
                definition =
                    LocalizedText(
                        japanese = "794年に開かれた都で、のちの京都。千年以上にわたって朝廷が置かれた。",
                        english = 
                            "The capital founded in 794, the city that became Kyoto. It was the " +
                                "seat of the imperial court for more than a thousand years.",
                    ),
            ),
            GlossaryTerm(
                term = LocalizedText("羅城門", "Rajōmon"),
                definition =
                    LocalizedText(
                        japanese = "平安京の南の正門。今は石碑だけが残り、東寺から西へ少し歩いた所にある。",
                        english = 
                            "The great southern gate of Heian-kyō. Only a stone marker remains, a " +
                                "short walk west of Tō-ji.",
                    ),
            ),
            GlossaryTerm(
                term = LocalizedText("朱雀大路", "Suzaku-ōji"),
                definition =
                    LocalizedText(
                        japanese = "羅城門から北の大内裏まで延びていた、都の中心の大通り。",
                        english = "The wide central avenue that ran north from Rajōmon to the imperial palace.",
                    ),
            ),
            GlossaryTerm(
                term = LocalizedText("空海", "Kūkai"),
                definition =
                    LocalizedText(
                        japanese = "真言宗を開いた僧。823年に東寺を託された。",
                        english = "Monk and founder of Shingon Buddhism. Tō-ji was entrusted to him in 823.",
                    ),
            ),
            GlossaryTerm(
                term = LocalizedText("下京", "Shimogyō"),
                definition =
                    LocalizedText(
                        japanese = "都の南側の町。現在は京都駅と商家の通りを含む区の名前。",
                        english = "The lower city. Today the ward that holds Kyoto Station and its merchant streets.",
                    ),
            ),
            GlossaryTerm(
                term = LocalizedText("町家", "Machiya"),
                definition =
                    LocalizedText(
                        japanese = "間口が狭く、通りに面して店を構える木造の家。駅の北側の通りに今も残っている。",
                        english = 
                            "Narrow wooden townhouses with shop fronts, still found in the streets " +
                                "north of the station.",
                    ),
            ),
        )
}
