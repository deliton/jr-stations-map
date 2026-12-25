package net.sakurabit.japanstationmap.core.design

import kotlin.math.roundToInt

enum class JRFace {
    SpaceGroteskMedium,
    SpaceGroteskBold,
    InterRegular,
    InterMedium,
    InterSemiBold,
    InterBold,
    NotoSansJPMedium,
    NotoSansJPBold,
    ;

    val isJapanese: Boolean get() = this == NotoSansJPMedium || this == NotoSansJPBold

    val ascent: Float
        get() =
            when (this) {
                SpaceGroteskMedium, SpaceGroteskBold -> 0.984f
                NotoSansJPMedium, NotoSansJPBold -> 1.16f
                else -> 1984f / 2048f
            }

    val descent: Float
        get() =
            when (this) {
                SpaceGroteskMedium, SpaceGroteskBold -> 0.292f
                NotoSansJPMedium, NotoSansJPBold -> 0.288f
                else -> 494f / 2048f
            }

    val lineHeight: Float get() = ascent + descent
}

enum class JRTextScale(
    private vararg val lineHeights: Int,
) {
    Title(31, 32, 33, 34, 37, 39, 41, 46, 51, 57, 62, 68),
    Title2(24, 25, 26, 28, 30, 32, 34, 41, 47, 52, 59, 66),
    Title3(22, 23, 24, 25, 28, 30, 32, 38, 44, 51, 58, 65),
    Headline(19, 20, 21, 22, 24, 26, 29, 34, 40, 48, 56, 62),
    Body(19, 20, 21, 22, 24, 26, 29, 34, 40, 48, 56, 62),
    Subheadline(16, 18, 19, 20, 22, 24, 28, 31, 37, 43, 50, 58),
    Footnote(16, 16, 16, 18, 20, 22, 24, 29, 33, 40, 46, 52),
    Caption(13, 13, 13, 16, 19, 21, 23, 28, 32, 39, 44, 51),
    Caption2(13, 13, 13, 13, 18, 20, 22, 25, 30, 35, 41, 48),
    ;

    fun size(
        points: Float,
        fontScale: Float,
    ): Float = (points * factor(fontScale)).roundToInt().toFloat()

    fun factor(fontScale: Float): Float {
        val steps = bodySizes.map { it / BODY_SIZE }
        val upper = steps.indexOfFirst { it > fontScale }
        return when (upper) {
            -1 -> ratio(steps.lastIndex) * fontScale / steps.last()
            0 -> ratio(0) * fontScale / steps.first()
            else -> {
                val share = (fontScale - steps[upper - 1]) / (steps[upper] - steps[upper - 1])
                ratio(upper - 1) + (ratio(upper) - ratio(upper - 1)) * share
            }
        }
    }

    private fun ratio(step: Int): Float = lineHeights[step] / lineHeights[LARGE].toFloat()

    companion object {
        const val ACCESSIBILITY_FONT_SCALE = 1.5f
        const val MEDIUM = 16f / 17f
        const val ACCESSIBILITY_3 = 40f / 17f
        const val ACCESSIBILITY_5 = 53f / 17f
        private const val BODY_SIZE = 17f
        private const val LARGE = 3
        private val bodySizes = listOf(14, 15, 16, 17, 19, 21, 23, 28, 33, 40, 47, 53)
    }
}

data class JRTextMetrics(
    val size: Float,
    val tracking: Float = 0f,
    val lineHeight: Float = 0f,
) {
    val lineSpacing: Float get() = if (lineHeight > 0) lineHeight * size - size else 0f
}

enum class JRTextStyle(
    val token: String,
    val face: JRFace,
    val metrics: JRTextMetrics,
    val scale: JRTextScale = JRTextScale.Body,
) {
    TitleStation("title-station", JRFace.SpaceGroteskBold, JRTextMetrics(38f, -1f), JRTextScale.Title),
    TitlePlace("title-place", JRFace.SpaceGroteskBold, JRTextMetrics(36f, -1f), JRTextScale.Title),
    TitleStory("title-story", JRFace.SpaceGroteskBold, JRTextMetrics(34f, -0.8f, 1.1f), JRTextScale.Title),
    TitlePage("title-page", JRFace.SpaceGroteskBold, JRTextMetrics(32f, -0.8f), JRTextScale.Title),
    TitleSheet("title-sheet", JRFace.SpaceGroteskBold, JRTextMetrics(32f, -0.5f), JRTextScale.Title),
    TitleToday("title-today", JRFace.SpaceGroteskBold, JRTextMetrics(26f, -0.5f), JRTextScale.Title2),
    StatValue("stat-value", JRFace.SpaceGroteskBold, JRTextMetrics(22f), JRTextScale.Title2),
    Year("year", JRFace.SpaceGroteskBold, JRTextMetrics(22f, -0.4f), JRTextScale.Title2),
    Heading("heading", JRFace.SpaceGroteskBold, JRTextMetrics(20f), JRTextScale.Title3),
    Term("term", JRFace.SpaceGroteskBold, JRTextMetrics(17f), JRTextScale.Headline),
    ResultName("result-name", JRFace.SpaceGroteskMedium, JRTextMetrics(16f), JRTextScale.Headline),
    CardTitle("card-title", JRFace.SpaceGroteskBold, JRTextMetrics(15f, 0f, 1.25f), JRTextScale.Headline),
    MapStation("map-station", JRFace.SpaceGroteskBold, JRTextMetrics(13f), JRTextScale.Caption2),
    BodyLong("body-long", JRFace.InterRegular, JRTextMetrics(15f, 0f, 1.6f)),
    BodyIntro("body-intro", JRFace.InterRegular, JRTextMetrics(15f, 0f, 1.55f)),
    Body("body", JRFace.InterRegular, JRTextMetrics(14f, 0f, 1.55f)),
    BodyCompact("body-compact", JRFace.InterRegular, JRTextMetrics(14f, 0f, 1.5f)),
    Subtitle("subtitle", JRFace.InterRegular, JRTextMetrics(14f), JRTextScale.Subheadline),
    Input("input", JRFace.InterMedium, JRTextMetrics(16f)),
    Cta("cta", JRFace.InterSemiBold, JRTextMetrics(16f)),
    Button("button", JRFace.InterSemiBold, JRTextMetrics(15f)),
    Placeholder("placeholder", JRFace.InterMedium, JRTextMetrics(15f)),
    Segment("segment", JRFace.InterSemiBold, JRTextMetrics(14f), JRTextScale.Subheadline),
    Chip("chip", JRFace.InterSemiBold, JRTextMetrics(13f), JRTextScale.Subheadline),
    Caption("caption", JRFace.InterRegular, JRTextMetrics(13f, 0f, 1.5f), JRTextScale.Footnote),
    CaptionStrong("caption-strong", JRFace.InterSemiBold, JRTextMetrics(13f), JRTextScale.Footnote),
    Status("status", JRFace.InterMedium, JRTextMetrics(13f), JRTextScale.Footnote),
    Label("label", JRFace.InterSemiBold, JRTextMetrics(12f)),
    Eyebrow("eyebrow", JRFace.InterSemiBold, JRTextMetrics(12f, 1f), JRTextScale.Caption),
    EyebrowStrong("eyebrow-strong", JRFace.InterBold, JRTextMetrics(12f, 0.8f), JRTextScale.Caption),
    Meta("meta", JRFace.InterRegular, JRTextMetrics(12f), JRTextScale.Caption),
    SmallLabel("small-label", JRFace.InterSemiBold, JRTextMetrics(11f), JRTextScale.Caption2),
    Badge("badge", JRFace.InterBold, JRTextMetrics(11f, 1f), JRTextScale.Caption2),
    JpTitle("jp-title", JRFace.NotoSansJPBold, JRTextMetrics(24f), JRTextScale.Title2),
    JpSheet("jp-sheet", JRFace.NotoSansJPBold, JRTextMetrics(20f), JRTextScale.Title3),
    JpTerm("jp-term", JRFace.NotoSansJPBold, JRTextMetrics(15f), JRTextScale.Headline),
    JpEyebrow("jp-eyebrow", JRFace.NotoSansJPBold, JRTextMetrics(14f), JRTextScale.Subheadline),
    JpResult("jp-result", JRFace.NotoSansJPBold, JRTextMetrics(12f), JRTextScale.Caption2),
    JpLabel("jp-label", JRFace.NotoSansJPBold, JRTextMetrics(11f), JRTextScale.Caption2),
    JpTag("jp-tag", JRFace.NotoSansJPBold, JRTextMetrics(10f, 0.3f), JRTextScale.Caption2),
    JpCaption("jp-caption", JRFace.NotoSansJPMedium, JRTextMetrics(11f), JRTextScale.Caption2),
}
