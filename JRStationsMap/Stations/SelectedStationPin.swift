import SwiftUI

struct SelectedStation: Equatable {
    let id: String
    let name: LocalizedText
    let coordinate: Coordinate
    let lines: [RailLine]

    init(id: String, name: LocalizedText, coordinate: Coordinate, lines: [RailLine]) {
        self.id = id
        self.name = name
        self.coordinate = coordinate
        self.lines = lines
    }

    init(_ detail: StationDetail) {
        self.init(
            id: detail.id, name: detail.summary.name.withoutStation, coordinate: detail.summary.coordinate,
            lines: SearchMeta.chips(detail.lines.map(\.line))
        )
    }

    func hub(at stationID: String) -> SelectedStation? {
        id == stationID ? self : nil
    }
}

struct HubPointer: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

struct HubTouchArea: Shape {
    let label: CGRect

    func path(in rect: CGRect) -> Path {
        let station = CGRect(x: rect.midX, y: rect.midY, width: 0, height: 0)
        let ring = station.offsetBy(dx: 0, dy: -StationHub.lift).insetBy(dx: -Size.hub / 2, dy: -Size.hub / 2)
        return Path { path in
            path.addEllipse(in: ring)
            path.addEllipse(in: station.insetBy(dx: -Size.hit / 2, dy: -Size.hit / 2))
            path.addRect(label.offsetBy(dx: rect.midX, dy: rect.midY))
        }
    }
}

struct StationHub: View {
    nonisolated static let lift: CGFloat = 33
    static let pointer = CGSize(width: 14, height: 9)
    nonisolated static let labelTop: CGFloat = 28
    nonisolated static let top = lift + Size.hub / 2 + 3
    static let height = 2 * (top + StationHubLabel.height)

    let station: SelectedStation
    var labelIsAbove = false

    var body: some View {
        ZStack {
            HubPointer()
                .fill(Color(.onColored))
                .frame(width: Self.pointer.width, height: Self.pointer.height)
                .offset(y: -Self.pointer.height / 2)
            InterchangeHub(lines: station.lines)
                .offset(y: -Self.lift)
            StationHubLabel(name: station.name)
                .offset(y: Self.labelBox(above: labelIsAbove).midY)
        }
        .frame(width: Size.hub, height: Self.height)
        .contentShape(.interaction, HubTouchArea(label: Self.labelBox(above: labelIsAbove)))
        .contentShape(.accessibility, Rectangle())
    }

    nonisolated static func labelBox(width: CGFloat = MapPinLayout.nameSize.width, above: Bool) -> CGRect {
        CGRect(
            x: -width / 2, y: above ? -top - StationHubLabel.height : labelTop, width: width,
            height: StationHubLabel.height
        )
    }
}

struct StationPin<Dot: View>: View {
    static var grow: AnyTransition { .scale(scale: 0.4).combined(with: .opacity) }

    let hub: SelectedStation?
    var labelIsAbove = false
    @ViewBuilder let dot: () -> Dot
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if let hub {
                StationHub(station: hub, labelIsAbove: labelIsAbove)
                    .transition(reduceMotion ? AnyTransition.opacity : Self.grow)
            } else {
                dot()
                    .frame(width: Size.hit, height: Size.hit)
                    .contentShape(Circle())
                    .transition(.opacity)
            }
        }
        .animation(Motion.respecting(reduceMotion, Motion.snappy), value: hub == nil)
    }
}

#Preview("Map · Selected station pin", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) {
        HStack(spacing: Space.pt28) {
            StationPin(hub: nil) { StationDot(color: RailLine.kyoto.color) }
            ForEach([1, 3, 5], id: \.self) { count in
                StationPin(hub: StationSample.hub(lines: count)) { StationDot(color: RailLine.kyoto.color) }
            }
        }
    }
}
