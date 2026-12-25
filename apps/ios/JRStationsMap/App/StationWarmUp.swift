import SwiftUI
import UIKit

enum StationWarmUp {
    static let page = CGRect(x: 0, y: 0, width: 393, height: 852)
    static let textWidth: CGFloat = 330

    static func sample(from store: any StationStore) async -> StationContent? {
        let center = Coordinate(StationMapDefaults.start.center)
        guard let station = try? await store.nearestStations(to: center, limit: 1).first else { return nil }
        return try? await StationContent.load(id: station.id, from: store)
    }

    static func measureText(of content: StationContent, locale: Locale = AppLanguage.locale()) {
        let name = content.detail.summary.name
        let title = name.japanese + name.english
        for style in oneStylePerFont() {
            _ = height(of: title, style: style)
        }
        for text in [content.detail.about, content.fact?.text].compactMap({ $0 }) {
            _ = height(of: text.resolved(for: locale), style: .body)
        }
    }

    static func oneStylePerFont() -> [JRTextStyle] {
        var seen = Set<String>()
        return JRTextStyle.all.filter { seen.insert($0.fontName).inserted }
    }

    static func height(of text: String, style: JRTextStyle) -> CGFloat {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakStrategy = .standard
        let font = UIFont(descriptor: UIFontDescriptor(name: style.fontName, size: style.size), size: style.size)
        let string = NSAttributedString(string: text, attributes: [.font: font, .paragraphStyle: paragraph])
        let room = CGSize(width: textWidth, height: .greatestFiniteMagnitude)
        return string.boundingRect(with: room, options: .usesLineFragmentOrigin, context: nil).height
    }

    @MainActor
    @discardableResult
    static func layOut(_ content: StationContent, locale: Locale = AppLanguage.locale()) -> UIWindow? {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        return scene.map { layOut(content, locale: locale, in: $0) }
    }

    @MainActor
    private static func layOut(_ content: StationContent, locale: Locale, in scene: UIWindowScene) -> UIWindow {
        let window = UIWindow(windowScene: scene)
        window.frame = page
        window.windowLevel = UIWindow.Level(rawValue: UIWindow.Level.normal.rawValue - 1)
        window.accessibilityElementsHidden = true
        window.rootViewController = UIHostingController(
            rootView: StationOverview(content: content)
                .environment(Router())
                .environment(\.locale, locale)
        )
        window.isHidden = false
        window.layoutIfNeeded()
        window.isHidden = true
        return window
    }
}
