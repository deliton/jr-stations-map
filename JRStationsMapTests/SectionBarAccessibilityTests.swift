import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
struct SectionBarAccessibilityTests {
    @Test func voiceOverIsToldThatTheSectionsAreATabBar() {
        let bar = SegmentedControl(options: Segment.stationSections, selection: .constant(Segment.overview.id))
        let announced = Self.outerModifier(of: bar.body)
        #expect(!announced.isEmpty)
        #expect(announced == Self.container(with: .isTabBar))
        #expect(announced != Self.container(with: .isHeader))
        #expect(announced != Self.container(with: []))
    }

    static func container(with traits: AccessibilityTraits) -> String {
        outerModifier(of: Color.clear.accessibilityElement(children: .contain).accessibilityAddTraits(traits))
    }

    static func outerModifier(of view: some View) -> String {
        guard let modifier = Mirror(reflecting: view).descendant("modifier") else { return "" }
        var description = ""
        dump(modifier, to: &description)
        return description
    }
}
