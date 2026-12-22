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
            lines: detail.lines.map { RailLine($0.line) }
        )
    }

    var isShinkansenStop: Bool {
        lines.contains(where: \.isShinkansen)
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
    nonisolated static let tagRise = lift - ShinkansenTag.box(radius: Size.hub / 2).minY + 2 - top
    static let height = 2 * (top + StationHubLabel.height)

    let station: SelectedStation
    var labelIsAbove = false
    var tag: TagSide? = .right

    var body: some View {
        ZStack {
            HubPointer()
                .fill(Color(.onColored))
                .frame(width: Self.pointer.width, height: Self.pointer.height)
                .offset(y: -Self.pointer.height / 2)
            InterchangeHub(lines: station.lines)
                .shinkansenStop(station.isShinkansenStop, tag: tag, radius: Size.hub / 2)
                .offset(y: -Self.lift)
            StationHubLabel(name: station.name)
                .offset(y: Self.labelBox(for: station, above: labelIsAbove).midY)
        }
        .frame(width: Size.hub, height: Self.height)
        .contentShape(.interaction, HubTouchArea(label: touchedLabel))
        .contentShape(.accessibility, Rectangle())
    }

    private var touchedLabel: CGRect {
        let box = Self.labelBox(for: station, above: labelIsAbove)
        let reach = max(0, MapPinLayout.nameSize.width - box.width) / 2
        return box.insetBy(dx: -reach, dy: 0)
    }

    nonisolated static func labelBox(for station: SelectedStation, above: Bool) -> CGRect {
        let box = labelBox(width: StationHubLabel.width(of: station.name), above: above)
        return above && station.isShinkansenStop ? box.offsetBy(dx: 0, dy: -tagRise) : box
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
    var tag: TagSide? = .right
    @ViewBuilder let dot: () -> Dot
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if let hub {
                StationHub(station: hub, labelIsAbove: labelIsAbove, tag: tag)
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
