import CoreText
import UIKit

enum JRFontFace: String, CaseIterable, Identifiable {
    case interRegular = "Inter-Regular"
    case interMedium = "Inter-Medium"
    case interSemiBold = "Inter-SemiBold"
    case spaceGroteskMedium = "SpaceGrotesk-Medium"
    case spaceGroteskSemiBold = "SpaceGrotesk-SemiBold"
    case spaceGroteskBold = "SpaceGrotesk-Bold"
    case notoSansJPMedium = "NotoSansJP-Medium"
    case notoSansJPBold = "NotoSansJP-Bold"

    var id: String { rawValue }

    var postScriptName: String { rawValue }

    var isAvailable: Bool {
        UIFont(name: postScriptName, size: 12) != nil
    }

    func fileURL(in bundle: Bundle) -> URL? {
        bundle.url(forResource: rawValue, withExtension: "ttf")
    }

    @discardableResult
    static func registerAll(in bundle: Bundle = .main) -> [JRFontFace] {
        let missing = allCases.filter { !$0.isAvailable }
        for url in missing.compactMap({ $0.fileURL(in: bundle) }) {
            _ = CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
        return allCases.filter { !$0.isAvailable }
    }
}
