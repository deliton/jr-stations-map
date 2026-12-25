package net.sakurabit.japanstationmap.core.data

import java.text.Normalizer

object Kana {
    private const val SHIFT = 'ァ' - 'ぁ'
    private const val LONG_MARK = 'ー'
    private const val VOICING_MARK = '\u3099'
    private val vowels = listOf(
        'あ' to "ぁあかがさざただなはばぱまゃやらゎわ",
        'い' to "ぃいきぎしじちぢにひびぴみりゐ",
        'う' to "ぅうくぐすずっつづぬふぶぷむゅゆるゔ",
        'え' to "ぇえけげせぜてでねへべぺめれゑ",
        'お' to "ぉおこごそぞとどのほぼぽもょよろを",
    ).flatMap { (vowel, sounds) -> sounds.map { it to vowel } }.toMap()
    private val exceptions = mapOf(
        'ヵ' to "か",
        'ヶ' to "け",
        'ヷ' to "わ$VOICING_MARK",
        'ヸ' to "ゐ$VOICING_MARK",
        'ヹ' to "ゑ$VOICING_MARK",
        'ヺ' to "を$VOICING_MARK",
    )

    fun hiragana(text: String): String {
        val reading = StringBuilder(text.length)
        for (character in text) {
            when (character) {
                in exceptions -> reading.append(exceptions[character])
                in 'ァ'..'ヴ', 'ヽ', 'ヾ' -> reading.append(character - SHIFT)
                LONG_MARK -> reading.append(vowels[reading.lastOrNull()] ?: LONG_MARK)
                else -> reading.append(character)
            }
        }
        return Normalizer.normalize(reading, Normalizer.Form.NFC)
    }
}
