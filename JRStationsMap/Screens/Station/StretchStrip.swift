import SwiftUI

struct StripIndexKey: LayoutValueKey {
    static let defaultValue = 0
}

struct StripLayout: Layout {
    static let slots: CGFloat = 3

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        let slot = ProposedViewSize(width: width / Self.slots, height: nil)
        return CGSize(width: width, height: subviews.map { $0.sizeThatFits(slot).height }.reduce(0, max))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        let slot = bounds.width / Self.slots
        for subview in subviews {
            let place = CGFloat(subview[StripIndexKey.self] + 1)
            subview.place(
                at: CGPoint(x: bounds.minX + slot * place, y: bounds.minY),
                proposal: ProposedViewSize(width: slot, height: nil)
            )
        }
    }
}

struct StripShift: GeometryEffect {
    var stops: CGFloat
    let slotsAcross: CGFloat

    var animatableData: CGFloat {
        get { stops }
        set { stops = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: stops * size.width / slotsAcross, y: 0))
    }
}

struct StretchStrip: View {
    let stretch: LineStretch
    let color: Color
    let focusedStop: AccessibilityFocusState<Int?>.Binding
    let onOpen: (Int) -> Void

    var body: some View {
        StripLayout {
            ForEach(stretch.window, id: \.self) { index in
                StretchStopCell(cell: stretch.cell(at: index), color: color, onOpen: onOpen)
                    .accessibilityFocused(focusedStop, equals: index)
                    .transition(.identity)
                    .layoutValue(key: StripIndexKey.self, value: index)
            }
            StretchMarker(color: color, isMoving: stretch.isMoving)
                .modifier(StripShift(stops: CGFloat(stretch.focus), slotsAcross: 1))
        }
        .modifier(StripShift(stops: -CGFloat(stretch.center), slotsAcross: StripLayout.slots))
        .clipped()
        .contentShape(Rectangle())
    }
}

struct StretchMarker: View {
    static let movingScale: CGFloat = 0.6

    let color: Color
    let isMoving: Bool

    var body: some View {
        Circle()
            .fill(color)
            .overlay(Circle().strokeBorder(Color(.surface), lineWidth: 4))
            .overlay(Circle().strokeBorder(color, lineWidth: 2).padding(-2))
            .frame(width: 24, height: 24)
            .scaleEffect(isMoving ? Self.movingScale : 1)
            .animation(Motion.snappy, value: isMoving)
            .frame(maxWidth: .infinity)
            .frame(height: Size.hit)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

struct StretchStopStyle: ButtonStyle {
    let isOpenable: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(isOpenable && configuration.isPressed ? 0.6 : 1)
    }
}

struct StretchStopCell: View {
    let cell: StretchCell
    let color: Color
    let onOpen: (Int) -> Void

    var body: some View {
        if let stop = cell.stop {
            Button(action: open) {
                VStack(spacing: 0) {
                    track
                    StretchStopLabel(stop: stop, role: cell.role)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(StretchStopStyle(isOpenable: !cell.isSelected))
            .allowsHitTesting(cell.isVisible)
            .accessibilityAddTraits(cell.isSelected ? .isSelected : [])
            .accessibilityHidden(!cell.isVisible)
            .accessibilityIdentifier("station.stop.\(stop.station.id)")
        } else {
            Text("終点")
                .jrTextStyle(.smallLabel)
                .foregroundStyle(Color(.textSecondary))
                .frame(maxWidth: .infinity)
                .padding(.top, Size.hit)
                .accessibilityHidden(!cell.isVisible)
        }
    }

    func open() {
        onOpen(cell.index)
    }

    private var track: some View {
        ZStack {
            HStack(spacing: 0) {
                Rectangle().fill(cell.hasLineBefore ? color : .clear)
                Rectangle().fill(cell.hasLineAfter ? color : .clear)
            }
            .frame(height: 4)
            Circle()
                .fill(Color(.surface))
                .overlay(Circle().strokeBorder(color, lineWidth: 4))
                .frame(width: 16, height: 16)
        }
        .frame(height: Size.hit)
        .accessibilityHidden(true)
    }
}

struct StretchStopLabel: View {
    static let twoLines = "0\n0"

    let stop: LineStop
    let role: StretchRole
    @Environment(\.locale) private var locale

    var body: some View {
        ZStack(alignment: .top) {
            text(name: Self.twoLines, counterpart: " ")
                .hidden()
            text(
                name: StopName.short(stop.station.name.resolved(for: locale)),
                counterpart: StopName.short(stop.station.name.counterpart(for: locale))
            )
        }
        .padding(.horizontal, Space.pt4)
        .padding(.bottom, Space.pt6)
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .top)
    }

    private func text(name: String, counterpart: String) -> some View {
        VStack(spacing: Space.pt2) {
            Text(role.title)
                .textCase(.uppercase)
                .jrTextStyle(.smallLabel)
                .foregroundStyle(Color(.textSecondary))
            Text(name)
                .jrTextStyle(role == .current ? .captionStrong : .caption)
                .foregroundStyle(Color(role == .current ? .ink : .textLabel))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text(counterpart)
                .jrTextStyle(.jpCaption)
                .foregroundStyle(Color(.textSecondary))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .accessibilityHidden(true)
        }
    }
}

extension StretchRole {
    var title: LocalizedStringKey {
        switch self {
        case .previous: "前"
        case .current: "表示中"
        case .next: "次"
        }
    }
}

enum StopName {
    static let suffixes = [" Station", "駅"]

    static func short(_ name: String) -> String {
        for suffix in suffixes where name.hasSuffix(suffix) && name.count > suffix.count {
            return String(name.dropLast(suffix.count))
        }
        return name
    }

    static func short(_ name: LocalizedText) -> LocalizedText {
        LocalizedText(japanese: short(name.japanese), english: short(name.english))
    }
}
