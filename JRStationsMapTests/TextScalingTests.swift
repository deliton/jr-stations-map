import SwiftUI
import Testing

@testable import JRStationsMap

struct TextScalingTests {
    @Test(arguments: JRTextStyle.all.map(\.token))
    func atTheDefaultSizeEveryStyleKeepsItsDesignSpacing(token: String) throws {
        let style = try #require(JRTextStyle.all.first { $0.token == token })
        #expect(abs(style.scaled(style.tracking, at: .large) - style.tracking) < 0.001)
        #expect(abs(style.scaled(style.lineSpacing, at: .large) - style.lineSpacing) < 0.001)
    }

    @Test func spacingGrowsWithTheTextAndTitlesGrowLessThanBodyText() {
        let body = JRTextStyle.body.scaled(10, at: .accessibility3)
        let title = JRTextStyle.titleStation.scaled(10, at: .accessibility3)
        #expect(body > 15)
        #expect(title > 10)
        #expect(title < body)
        #expect(JRTextStyle.eyebrow.scaled(1, at: .xSmall) < 1)
        #expect(JRTextStyle.titleStation.scaled(-1, at: .accessibility3) < -1)
    }
}
