import Foundation
import Testing

@testable import JRStationsMap

@MainActor
struct AppPageTests {
    static let site = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appending(path: "docs/site")

    @Test(arguments: [
        (AppPage.privacy, "ja_JP", "ja/privacy/"),
        (.support, "ja_JP", "ja/support/"),
        (.privacy, "en_US", "en/privacy/"),
        (.support, "pt_BR", "en/support/"),
    ])
    func aRowOpensThePageInTheLanguageOfTheApp(page: AppPage, language: String, path: String) {
        let opened = Box<URL?>(nil)
        let url = page.url(for: Locale(identifier: language))
        AppPageRow(page: page, url: url) { opened.value = $0 }.open()
        #expect(opened.value?.absoluteString == AppPage.site + path)
    }

    @Test(arguments: AppPage.allCases, ["ja", "en"])
    func everyPageTheAppOpensIsWritten(page: AppPage, language: String) throws {
        let file = Self.site.appending(path: page.path(for: Locale(identifier: language)) + "index.html")
        let html = try String(contentsOf: file, encoding: .utf8)
        #expect(html.contains("<html lang=\"\(language)\">"))
    }
}
