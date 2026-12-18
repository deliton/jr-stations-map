import Testing
import UIKit

@testable import JRStationsMap

@MainActor
struct DesignAssetsTests {
    @Test func everyFontIsBundledAndRegistered() {
        #expect(JRFontFace.registerAll().isEmpty)
        for face in JRFontFace.allCases {
            #expect(face.fileURL(in: .main) != nil, "\(face.rawValue).ttf is missing from the app bundle")
            #expect(face.isAvailable, "\(face.postScriptName) is not registered")
            #expect(face.id == face.postScriptName)
        }
    }

    @Test func fontLicencesShipWithTheFonts() {
        for family in ["Inter", "SpaceGrotesk", "NotoSansJP"] {
            #expect(Bundle.main.url(forResource: "\(family)-OFL", withExtension: "txt") != nil)
        }
    }

    @Test func registeringFromABundleWithoutFontsReportsNothingNew() {
        let bundle = Bundle(for: BundleMarker.self)
        #expect(JRFontFace.interRegular.fileURL(in: bundle) == nil)
        #expect(JRFontFace.registerAll(in: bundle).isEmpty)
    }

    @Test func everyIconResolvesAsATemplateImage() throws {
        #expect(JRIcon.allCases.count == 27)
        for icon in JRIcon.allCases {
            let image = try #require(UIImage(named: icon.rawValue), "\(icon.rawValue) is missing")
            #expect(image.renderingMode == .alwaysTemplate)
            #expect(icon.id == icon.rawValue)
        }
        #expect(JRIcon.chevronLeft.name == "ChevronLeft")
    }
}

private final class BundleMarker {}
