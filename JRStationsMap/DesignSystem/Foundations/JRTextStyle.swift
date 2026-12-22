import SwiftUI

struct JRTextStyle {
    let token: String
    let fontName: String
    let size: CGFloat
    var tracking: CGFloat = 0
    var lineHeight: CGFloat = 0

    static let titleStation = JRTextStyle(token: "title-station", fontName: "SpaceGrotesk-Bold", size: 38, tracking: -1)
    static let titlePlace = JRTextStyle(token: "title-place", fontName: "SpaceGrotesk-Bold", size: 36, tracking: -1)
    static let titleStory = JRTextStyle(
        token: "title-story", fontName: "SpaceGrotesk-Bold", size: 34, tracking: -0.8, lineHeight: 1.1
    )
    static let titlePage = JRTextStyle(token: "title-page", fontName: "SpaceGrotesk-Bold", size: 32, tracking: -0.8)
    static let titleSheet = JRTextStyle(token: "title-sheet", fontName: "SpaceGrotesk-Bold", size: 32, tracking: -0.5)
    static let titleToday = JRTextStyle(token: "title-today", fontName: "SpaceGrotesk-Bold", size: 26, tracking: -0.5)
    static let statValue = JRTextStyle(token: "stat-value", fontName: "SpaceGrotesk-Bold", size: 22)
    static let year = JRTextStyle(token: "year", fontName: "SpaceGrotesk-Bold", size: 22, tracking: -0.4)
    static let heading = JRTextStyle(token: "heading", fontName: "SpaceGrotesk-Bold", size: 20)
    static let term = JRTextStyle(token: "term", fontName: "SpaceGrotesk-Bold", size: 17)
    static let resultName = JRTextStyle(token: "result-name", fontName: "SpaceGrotesk-Medium", size: 16)
    static let cardTitle = JRTextStyle(token: "card-title", fontName: "SpaceGrotesk-Bold", size: 15, lineHeight: 1.25)
    static let mapStation = JRTextStyle(token: "map-station", fontName: "SpaceGrotesk-Bold", size: 13)
    static let bodyLong = JRTextStyle(token: "body-long", fontName: "Inter-Regular", size: 15, lineHeight: 1.6)
    static let bodyIntro = JRTextStyle(token: "body-intro", fontName: "Inter-Regular", size: 15, lineHeight: 1.55)
    static let body = JRTextStyle(token: "body", fontName: "Inter-Regular", size: 14, lineHeight: 1.55)
    static let bodyCompact = JRTextStyle(token: "body-compact", fontName: "Inter-Regular", size: 14, lineHeight: 1.5)
    static let subtitle = JRTextStyle(token: "subtitle", fontName: "Inter-Regular", size: 14)
    static let input = JRTextStyle(token: "input", fontName: "Inter-Medium", size: 16)
    static let cta = JRTextStyle(token: "cta", fontName: "Inter-SemiBold", size: 16)
    static let button = JRTextStyle(token: "button", fontName: "Inter-SemiBold", size: 15)
    static let placeholder = JRTextStyle(token: "placeholder", fontName: "Inter-Medium", size: 15)
    static let segment = JRTextStyle(token: "segment", fontName: "Inter-SemiBold", size: 14)
    static let chip = JRTextStyle(token: "chip", fontName: "Inter-SemiBold", size: 13)
    static let caption = JRTextStyle(token: "caption", fontName: "Inter-Regular", size: 13, lineHeight: 1.5)
    static let captionStrong = JRTextStyle(token: "caption-strong", fontName: "Inter-SemiBold", size: 13)
    static let status = JRTextStyle(token: "status", fontName: "Inter-Medium", size: 13)
    static let label = JRTextStyle(token: "label", fontName: "Inter-SemiBold", size: 12)
    static let eyebrow = JRTextStyle(token: "eyebrow", fontName: "Inter-SemiBold", size: 12, tracking: 1)
    static let eyebrowStrong = JRTextStyle(token: "eyebrow-strong", fontName: "Inter-Bold", size: 12, tracking: 0.8)
    static let meta = JRTextStyle(token: "meta", fontName: "Inter-Regular", size: 12)
    static let smallLabel = JRTextStyle(token: "small-label", fontName: "Inter-SemiBold", size: 11)
    static let badge = JRTextStyle(token: "badge", fontName: "Inter-Bold", size: 11, tracking: 1)
    static let jpTitle = JRTextStyle(token: "jp-title", fontName: "NotoSansJP-Bold", size: 24)
    static let jpSheet = JRTextStyle(token: "jp-sheet", fontName: "NotoSansJP-Bold", size: 20)
    static let jpTerm = JRTextStyle(token: "jp-term", fontName: "NotoSansJP-Bold", size: 15)
    static let jpEyebrow = JRTextStyle(token: "jp-eyebrow", fontName: "NotoSansJP-Bold", size: 14)
    static let jpResult = JRTextStyle(token: "jp-result", fontName: "NotoSansJP-Bold", size: 12)
    static let jpLabel = JRTextStyle(token: "jp-label", fontName: "NotoSansJP-Bold", size: 11)
    static let jpTag = JRTextStyle(token: "jp-tag", fontName: "NotoSansJP-Bold", size: 10, tracking: 0.3)
    static let jpCaption = JRTextStyle(token: "jp-caption", fontName: "NotoSansJP-Medium", size: 11)

    static let all: [JRTextStyle] = [
        .titleStation, .titlePlace, .titleStory, .titlePage, .titleSheet, .titleToday, .statValue, .year, .heading,
        .term, .resultName, .cardTitle, .mapStation, .bodyLong, .bodyIntro, .body, .bodyCompact, .subtitle, .input,
        .cta, .button, .placeholder, .segment, .chip, .caption, .captionStrong, .status, .label, .eyebrow,
        .eyebrowStrong, .meta, .smallLabel, .badge, .jpTitle, .jpSheet, .jpTerm, .jpEyebrow, .jpResult, .jpLabel,
        .jpTag, .jpCaption,
    ]

    var font: Font { .custom(fontName, size: size) }

    var lineSpacing: CGFloat { lineHeight > 0 ? lineHeight * size - size : 0 }
}

extension View {
    func jrTextStyle(_ style: JRTextStyle) -> some View {
        font(style.font).tracking(style.tracking).lineSpacing(style.lineSpacing)
    }
}
