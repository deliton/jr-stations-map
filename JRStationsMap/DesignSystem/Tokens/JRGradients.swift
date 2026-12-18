import SwiftUI

struct JRTimelineStep: Identifiable, Hashable {
    let dot: JRColorToken
    let year: JRColorToken

    var id: String { dot.name }

    init(era: Int, dot: UInt32, year: UInt32) {
        self.dot = JRColorToken(name: "era\(era)", hex: dot)
        self.year = JRColorToken(name: "era\(era)Text", hex: year)
    }
}

enum JRGradients {
    static let timelineSteps = [
        JRTimelineStep(era: 1, dot: 0xFF5A3C, year: 0x9E3725),
        JRTimelineStep(era: 2, dot: 0xF94B55, year: 0x9A2E34),
        JRTimelineStep(era: 3, dot: 0xEE3F70, year: 0x932745),
        JRTimelineStep(era: 4, dot: 0xD9388E, year: 0x862258),
        JRTimelineStep(era: 5, dot: 0xB43FB0, year: 0x6F276D),
        JRTimelineStep(era: 6, dot: 0x8B4FD6, year: 0x563084),
        JRTimelineStep(era: 7, dot: 0x5B66EE, year: 0x383F93),
        JRTimelineStep(era: 8, dot: 0x2F80FF, year: 0x1D4F9E),
    ]

    static let timelineGlow = JRColorToken(name: "timelineGlow", hex: 0xA845C2, opacity: 0.35)

    static var timeline: LinearGradient {
        LinearGradient(
            stops: [
                Gradient.Stop(color: JRPalette.heritage.color, location: 0),
                Gradient.Stop(color: timelineSteps[2].dot.color, location: 0.3),
                Gradient.Stop(color: timelineGlow.withOpacity(1).color, location: 0.6),
                Gradient.Stop(color: JRPalette.accentBlue.color, location: 1),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    static var now: LinearGradient { JRRailLine.kyoto.gradient }

    static func timelineStep(at index: Int, of count: Int) -> JRTimelineStep {
        let last = timelineSteps.count - 1
        guard count > 1 else { return timelineSteps[0] }
        let position = Double(min(max(index, 0), count - 1)) / Double(count - 1)
        return timelineSteps[Int((position * Double(last)).rounded())]
    }
}
