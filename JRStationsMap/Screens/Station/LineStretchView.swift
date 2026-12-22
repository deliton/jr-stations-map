import SwiftUI

struct LineStretchView: View {
    let lineID: String
    let color: Color
    @Binding var stretch: LineStretch
    let onOpen: (LineStop) -> Void

    var body: some View {
        VStack(spacing: Space.pt10) {
            HStack(alignment: .top, spacing: Space.pt4) {
                stepButton(icon: .back, label: "前の駅", disabled: stretch.atStart, action: back)
                    .accessibilityIdentifier("station.line.\(lineID).previous")
                HStack(alignment: .top, spacing: 0) {
                    ForEach(stretch.slots, id: \.role) { slot in
                        StretchSlotView(slot: slot, color: color, onOpen: onOpen)
                            .frame(maxWidth: .infinity)
                    }
                }
                stepButton(icon: .chevronRight, label: "次の駅", disabled: stretch.atEnd, action: forward)
                    .accessibilityIdentifier("station.line.\(lineID).next")
            }
            Text("この区間の\(stretch.position)駅目（全\(stretch.stops.count)駅）")
                .jrTextStyle(.label)
                .foregroundStyle(Color(.textSecondary))
                .accessibilityIdentifier("station.line.\(lineID).position")
        }
    }

    func back() {
        stretch.stepBack()
    }

    func forward() {
        stretch.stepForward()
    }

    private func stepButton(
        icon: ImageResource, label: LocalizedStringKey, disabled: Bool, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            JRIcon(resource: icon, size: Size.iconMD)
                .foregroundStyle(Color(.ink))
                .frame(width: Size.hit, height: Size.hit)
                .background(Color(.surfaceSunken), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .opacity(disabled ? 0.4 : 1)
        .accessibilityLabel(label)
    }
}

struct StretchSlotView: View {
    let slot: StretchSlot
    let color: Color
    let onOpen: (LineStop) -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(spacing: 0) {
            track
            if let stop = slot.stop, slot.isHere {
                label(for: stop)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("station.stop.\(stop.station.id)")
            } else if let stop = slot.stop {
                Button(action: open) {
                    label(for: stop)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("station.stop.\(stop.station.id)")
            } else {
                Text("終点")
                    .jrTextStyle(.smallLabel)
                    .foregroundStyle(Color(.textSecondary))
                    .frame(minHeight: 64, alignment: .top)
            }
        }
    }

    private var isFocused: Bool { slot.role == .current }

    func open() {
        if let stop = slot.stop {
            onOpen(stop)
        }
    }

    private var track: some View {
        ZStack {
            HStack(spacing: 0) {
                Rectangle().fill(slot.hasLineBefore ? color : .clear)
                Rectangle().fill(slot.hasLineAfter ? color : .clear)
            }
            .frame(height: 4)
            if slot.stop != nil {
                Circle()
                    .fill(isFocused ? color : Color(.surface))
                    .overlay(Circle().strokeBorder(isFocused ? Color(.surface) : color, lineWidth: 4))
                    .overlay(Circle().strokeBorder(color, lineWidth: 2).padding(-2).opacity(isFocused ? 1 : 0))
                    .frame(width: isFocused ? 24 : 16, height: isFocused ? 24 : 16)
            }
        }
        .frame(height: Size.hit)
        .accessibilityHidden(true)
    }

    private func label(for stop: LineStop) -> some View {
        VStack(spacing: Space.pt2) {
            Text(slot.role.title)
                .textCase(.uppercase)
                .jrTextStyle(.smallLabel)
                .foregroundStyle(Color(.textSecondary))
            Text(StopName.short(stop.station.name.resolved(for: locale)))
                .jrTextStyle(isFocused ? .captionStrong : .caption)
                .foregroundStyle(Color(isFocused ? .ink : .textLabel))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text(StopName.short(stop.station.name.counterpart(for: locale)))
                .jrTextStyle(.jpCaption)
                .foregroundStyle(Color(.textSecondary))
                .accessibilityHidden(true)
        }
        .padding(.horizontal, Space.pt4)
        .padding(.bottom, Space.pt6)
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .top)
        .contentShape(Rectangle())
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
}
