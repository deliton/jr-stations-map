import SwiftUI

struct JRTextStyle {
    let token: String
    let fontName: String
    let size: CGFloat
    var tracking: CGFloat = 0
    var lineHeight: CGFloat = 0
    var scale = JRTextScale.body

    static let titleStation = JRTextStyle(
        token: "title-station", fontName: "SpaceGrotesk-Bold", size: 38, tracking: -1, scale: .title)
    static let titlePlace = JRTextStyle(
        token: "title-place", fontName: "SpaceGrotesk-Bold", size: 36, tracking: -1, scale: .title)
    static let titleStory = JRTextStyle(
        token: "title-story", fontName: "SpaceGrotesk-Bold", size: 34, tracking: -0.8, lineHeight: 1.1, scale: .title)
    static let titlePage = JRTextStyle(
        token: "title-page", fontName: "SpaceGrotesk-Bold", size: 32, tracking: -0.8, scale: .title)
    static let titleSheet = JRTextStyle(
        token: "title-sheet", fontName: "SpaceGrotesk-Bold", size: 32, tracking: -0.5, scale: .title)
    static let titleToday = JRTextStyle(
        token: "title-today", fontName: "SpaceGrotesk-Bold", size: 26, tracking: -0.5, scale: .title2)
    static let statValue = JRTextStyle(token: "stat-value", fontName: "SpaceGrotesk-Bold", size: 22, scale: .title2)
    static let year = JRTextStyle(
        token: "year", fontName: "SpaceGrotesk-Bold", size: 22, tracking: -0.4, scale: .title2)
    static let heading = JRTextStyle(token: "heading", fontName: "SpaceGrotesk-Bold", size: 20, scale: .title3)
    static let term = JRTextStyle(token: "term", fontName: "SpaceGrotesk-Bold", size: 17, scale: .headline)
    static let resultName = JRTextStyle(
        token: "result-name", fontName: "SpaceGrotesk-Medium", size: 16, scale: .headline)
    static let cardTitle = JRTextStyle(
        token: "card-title", fontName: "SpaceGrotesk-Bold", size: 15, lineHeight: 1.25, scale: .headline)
    static let mapStation = JRTextStyle(token: "map-station", fontName: "SpaceGrotesk-Bold", size: 13, scale: .caption2)
    static let bodyLong = JRTextStyle(token: "body-long", fontName: "Inter-Regular", size: 15, lineHeight: 1.6)
    static let bodyIntro = JRTextStyle(token: "body-intro", fontName: "Inter-Regular", size: 15, lineHeight: 1.55)
    static let body = JRTextStyle(token: "body", fontName: "Inter-Regular", size: 14, lineHeight: 1.55)
    static let bodyCompact = JRTextStyle(token: "body-compact", fontName: "Inter-Regular", size: 14, lineHeight: 1.5)
    static let subtitle = JRTextStyle(token: "subtitle", fontName: "Inter-Regular", size: 14, scale: .subheadline)
    static let input = JRTextStyle(token: "input", fontName: "Inter-Medium", size: 16)
    static let cta = JRTextStyle(token: "cta", fontName: "Inter-SemiBold", size: 16)
    static let button = JRTextStyle(token: "button", fontName: "Inter-SemiBold", size: 15)
    static let placeholder = JRTextStyle(token: "placeholder", fontName: "Inter-Medium", size: 15)
    static let segment = JRTextStyle(token: "segment", fontName: "Inter-SemiBold", size: 14, scale: .subheadline)
    static let chip = JRTextStyle(token: "chip", fontName: "Inter-SemiBold", size: 13, scale: .subheadline)
    static let caption = JRTextStyle(
        token: "caption", fontName: "Inter-Regular", size: 13, lineHeight: 1.5, scale: .footnote)
    static let captionStrong = JRTextStyle(
        token: "caption-strong", fontName: "Inter-SemiBold", size: 13, scale: .footnote)
    static let status = JRTextStyle(token: "status", fontName: "Inter-Medium", size: 13, scale: .footnote)
    static let label = JRTextStyle(token: "label", fontName: "Inter-SemiBold", size: 12)
    static let eyebrow = JRTextStyle(
        token: "eyebrow", fontName: "Inter-SemiBold", size: 12, tracking: 1, scale: .caption)
    static let eyebrowStrong = JRTextStyle(
        token: "eyebrow-strong", fontName: "Inter-Bold", size: 12, tracking: 0.8, scale: .caption)
    static let meta = JRTextStyle(token: "meta", fontName: "Inter-Regular", size: 12, scale: .caption)
    static let smallLabel = JRTextStyle(token: "small-label", fontName: "Inter-SemiBold", size: 11, scale: .caption2)
    static let badge = JRTextStyle(token: "badge", fontName: "Inter-Bold", size: 11, tracking: 1, scale: .caption2)
    static let jpTitle = JRTextStyle(token: "jp-title", fontName: "NotoSansJP-Bold", size: 24, scale: .title2)
    static let jpSheet = JRTextStyle(token: "jp-sheet", fontName: "NotoSansJP-Bold", size: 20, scale: .title3)
    static let jpTerm = JRTextStyle(token: "jp-term", fontName: "NotoSansJP-Bold", size: 15, scale: .headline)
    static let jpEyebrow = JRTextStyle(token: "jp-eyebrow", fontName: "NotoSansJP-Bold", size: 14, scale: .subheadline)
    static let jpResult = JRTextStyle(token: "jp-result", fontName: "NotoSansJP-Bold", size: 12, scale: .caption2)
    static let jpLabel = JRTextStyle(token: "jp-label", fontName: "NotoSansJP-Bold", size: 11, scale: .caption2)
    static let jpTag = JRTextStyle(
        token: "jp-tag", fontName: "NotoSansJP-Bold", size: 10, tracking: 0.3, scale: .caption2)
    static let jpCaption = JRTextStyle(token: "jp-caption", fontName: "NotoSansJP-Medium", size: 11, scale: .caption2)

    static let all: [JRTextStyle] = [
        .titleStation, .titlePlace, .titleStory, .titlePage, .titleSheet, .titleToday, .statValue, .year, .heading,
        .term, .resultName, .cardTitle, .mapStation, .bodyLong, .bodyIntro, .body, .bodyCompact, .subtitle, .input,
        .cta, .button, .placeholder, .segment, .chip, .caption, .captionStrong, .status, .label, .eyebrow,
        .eyebrowStrong, .meta, .smallLabel, .badge, .jpTitle, .jpSheet, .jpTerm, .jpEyebrow, .jpResult, .jpLabel,
        .jpTag, .jpCaption,
    ]

    var font: Font { .custom(fontName, size: size, relativeTo: scale.font) }

    var lineSpacing: CGFloat { lineHeight > 0 ? lineHeight * size - size : 0 }

    func scaled(_ value: CGFloat, at dynamicTypeSize: DynamicTypeSize) -> CGFloat {
        guard dynamicTypeSize != .large else { return value }
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize))
        let scaledSize = UIFontMetrics(forTextStyle: scale.metrics).scaledValue(for: size, compatibleWith: traits)
        return value * scaledSize / size
    }
}

struct JRTextScale {
    let font: Font.TextStyle
    let metrics: UIFont.TextStyle

    static let title = JRTextScale(font: .title, metrics: .title1)
    static let title2 = JRTextScale(font: .title2, metrics: .title2)
    static let title3 = JRTextScale(font: .title3, metrics: .title3)
    static let headline = JRTextScale(font: .headline, metrics: .headline)
    static let body = JRTextScale(font: .body, metrics: .body)
    static let subheadline = JRTextScale(font: .subheadline, metrics: .subheadline)
    static let footnote = JRTextScale(font: .footnote, metrics: .footnote)
    static let caption = JRTextScale(font: .caption, metrics: .caption1)
    static let caption2 = JRTextScale(font: .caption2, metrics: .caption2)
}

struct JRTextStyleModifier: ViewModifier {
    let style: JRTextStyle
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        content
            .font(style.font)
            .tracking(style.scaled(style.tracking, at: dynamicTypeSize))
            .lineSpacing(style.scaled(style.lineSpacing, at: dynamicTypeSize))
    }
}

extension View {
    func jrTextStyle(_ style: JRTextStyle) -> some View {
        modifier(JRTextStyleModifier(style: style))
    }
}
