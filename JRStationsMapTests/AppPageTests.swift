import Foundation
import Testing

@testable import JRStationsMap

@MainActor
struct AppPageTests {
    @Test(arguments: [
        (AppPage.privacy, "ja_JP", "https://japanstationmap.sakurabit.net/ja/privacy"),
        (.support, "ja_JP", "https://japanstationmap.sakurabit.net/ja/support"),
        (.privacy, "en_US", "https://japanstationmap.sakurabit.net/en/privacy"),
        (.support, "pt_BR", "https://japanstationmap.sakurabit.net/en/support"),
    ])
    func aRowOpensThePageInTheLanguageOfTheApp(page: AppPage, language: String, address: String) {
        let opened = Box<URL?>(nil)
        let url = page.url(for: Locale(identifier: language))
        AppPageRow(page: page, url: url) { opened.value = $0 }.open()
        #expect(opened.value?.absoluteString == address)
    }
}
