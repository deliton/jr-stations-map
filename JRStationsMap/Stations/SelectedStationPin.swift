import SwiftUI

struct SelectedStation: Equatable {
    let id: String
    let coordinate: Coordinate
    let lines: [RailLine]

    init(_ detail: StationDetail) {
        id = detail.id
        coordinate = detail.summary.coordinate
        lines = detail.lines.map { RailLine($0.line) }
    }

    func hub(at stationID: String) -> [RailLine]? {
        id == stationID ? lines : nil
    }
}

struct StationPin<Dot: View>: View {
    static var hubSize: CGFloat { MapPinLayout.hubReach * 2 }
    static var grow: AnyTransition { .scale(scale: 0.4).combined(with: .opacity) }

    let hub: [RailLine]?
    @ViewBuilder let dot: () -> Dot
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let size = hub == nil ? Size.hit : Self.hubSize
        ZStack {
            if let hub {
                InterchangeHub(lines: hub)
                    .transition(reduceMotion ? AnyTransition.opacity : Self.grow)
            } else {
                dot()
                    .transition(.opacity)
            }
        }
        .frame(width: size, height: size)
        .contentShape(Circle())
        .animation(Motion.respecting(reduceMotion, Motion.snappy), value: hub == nil)
    }
}

#Preview("Map · Selected station pin", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) {
        HStack(spacing: Space.pt10) {
            StationPin(hub: nil) { StationDot(color: RailLine.kyoto.color) }
            ForEach([1, 2, 3, 5], id: \.self) { count in
                StationPin(hub: Array(RailLine.kyotoStation.prefix(count))) { StationDot(color: RailLine.kyoto.color) }
            }
        }
    }
}
