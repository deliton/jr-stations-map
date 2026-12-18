import SwiftUI

struct JRTextStyle: Identifiable, Hashable {
    let name: String
    let face: JRFontFace
    let size: CGFloat
    var tracking: CGFloat = 0
    var lineSpacing: CGFloat = 0
    var isUppercase = false

    var id: String { name }

    var anchor: Font.TextStyle {
        if size >= 28 { return .largeTitle }
        if size >= 20 { return .title2 }
        if size >= 15 { return .body }
        if size >= 13 { return .footnote }
        return .caption2
    }

    var font: Font {
        .custom(face.postScriptName, size: size, relativeTo: anchor)
    }
}

extension JRTextStyle {
    static let displayLarge = JRTextStyle(name: "displayLarge", face: .spaceGroteskBold, size: 38, tracking: -1)
    static let displayMedium = JRTextStyle(name: "displayMedium", face: .spaceGroteskBold, size: 34, tracking: -0.8)
    static let displaySmall = JRTextStyle(name: "displaySmall", face: .spaceGroteskBold, size: 32, tracking: -0.5)
    static let titleLarge = JRTextStyle(name: "titleLarge", face: .spaceGroteskBold, size: 26, tracking: -0.5)
    static let title = JRTextStyle(name: "title", face: .spaceGroteskBold, size: 22, tracking: -0.4)
    static let headline = JRTextStyle(name: "headline", face: .spaceGroteskBold, size: 20)
    static let subheadline = JRTextStyle(name: "subheadline", face: .spaceGroteskBold, size: 17)
    static let resultTitle = JRTextStyle(name: "resultTitle", face: .spaceGroteskMedium, size: 16)
    static let resultMatch = JRTextStyle(name: "resultMatch", face: .spaceGroteskBold, size: 16)
    static let cardTitle = JRTextStyle(name: "cardTitle", face: .spaceGroteskBold, size: 15)
    static let markerLabel = JRTextStyle(name: "markerLabel", face: .spaceGroteskBold, size: 13)
    static let markerNumber = JRTextStyle(name: "markerNumber", face: .spaceGroteskSemiBold, size: 12)

    static let buttonLarge = JRTextStyle(name: "buttonLarge", face: .interSemiBold, size: 16)
    static let input = JRTextStyle(name: "input", face: .interMedium, size: 16)
    static let bodyEmphasis = JRTextStyle(name: "bodyEmphasis", face: .interSemiBold, size: 15)
    static let bodyMedium = JRTextStyle(name: "bodyMedium", face: .interMedium, size: 15)
    static let body = JRTextStyle(name: "body", face: .interRegular, size: 15, lineSpacing: 6)
    static let bodySmall = JRTextStyle(name: "bodySmall", face: .interRegular, size: 14, lineSpacing: 5)
    static let label = JRTextStyle(name: "label", face: .interSemiBold, size: 14)
    static let secondary = JRTextStyle(name: "secondary", face: .interRegular, size: 13, lineSpacing: 4)
    static let secondaryMedium = JRTextStyle(name: "secondaryMedium", face: .interMedium, size: 13)
    static let chip = JRTextStyle(name: "chip", face: .interSemiBold, size: 13)
    static let eyebrow = JRTextStyle(name: "eyebrow", face: .interSemiBold, size: 12, tracking: 1, isUppercase: true)
    static let badge = JRTextStyle(name: "badge", face: .interSemiBold, size: 12)
    static let meta = JRTextStyle(name: "meta", face: .interRegular, size: 12)
    static let caption = JRTextStyle(name: "caption", face: .interSemiBold, size: 11)
    static let pill = JRTextStyle(name: "pill", face: .interSemiBold, size: 11, tracking: 1, isUppercase: true)
    static let micro = JRTextStyle(name: "micro", face: .interRegular, size: 10)

    static let japaneseDisplay = JRTextStyle(name: "japaneseDisplay", face: .notoSansJPBold, size: 24)
    static let japaneseTitle = JRTextStyle(name: "japaneseTitle", face: .notoSansJPBold, size: 20)
    static let japaneseBody = JRTextStyle(name: "japaneseBody", face: .notoSansJPBold, size: 15)
    static let japaneseLabel = JRTextStyle(name: "japaneseLabel", face: .notoSansJPBold, size: 12)
    static let japaneseCaption = JRTextStyle(name: "japaneseCaption", face: .notoSansJPBold, size: 11)
    static let japaneseMeta = JRTextStyle(name: "japaneseMeta", face: .notoSansJPMedium, size: 11)

    static let display = [displayLarge, displayMedium, displaySmall, titleLarge, title, headline, subheadline]
    static let interface = [
        resultTitle, resultMatch, cardTitle, markerLabel, markerNumber, buttonLarge, input, bodyEmphasis,
        bodyMedium, body, bodySmall, label, secondary, secondaryMedium, chip, eyebrow, badge, meta, caption, pill,
        micro,
    ]
    static let japanese = [japaneseDisplay, japaneseTitle, japaneseBody, japaneseLabel, japaneseCaption, japaneseMeta]
}

struct JRTextStyleModifier: ViewModifier {
    let style: JRTextStyle

    func body(content: Content) -> some View {
        content
            .font(style.font)
            .tracking(style.tracking)
            .lineSpacing(style.lineSpacing)
            .textCase(style.isUppercase ? .uppercase : nil)
    }
}

extension View {
    func jrTextStyle(_ style: JRTextStyle) -> some View {
        modifier(JRTextStyleModifier(style: style))
    }
}
