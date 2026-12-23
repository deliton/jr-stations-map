import SwiftUI

struct StationLineItem: Identifiable, Hashable, Sendable {
    let id: String
    let name: LocalizedText
    let color: Color
    let towardStart: LocalizedText?
    let towardEnd: LocalizedText?
    var stretch: LineStretch

    init?(profile: LineProfile, stationID: String) {
        let isLoop = profile.line.towardStart == nil && profile.line.towardEnd == nil
        guard let stretch = LineStretch(stops: profile.stops, stationID: stationID, isLoop: isLoop) else { return nil }
        id = profile.line.id
        name = profile.line.name
        color = LineColor.color(profile.line.colorHex)
        towardStart = profile.line.towardStart
        towardEnd = profile.line.towardEnd
        self.stretch = stretch
    }

    var directions: (start: LocalizedText?, end: LocalizedText?) {
        let first = stretch.here == 0 && stretch.stops.count > 1
        let last = stretch.here == stretch.stops.count - 1 && stretch.stops.count > 1
        let end = stretch.isOnBranch ? stretch.stops.last.map { StopName.short($0.station.name) } : towardEnd
        return (first ? nil : towardStart, last ? nil : end)
    }
}

@MainActor
struct StationLineActions {
    let onDepart: @MainActor (LineStop) -> Void
    let onLeave: @MainActor (StationDeparture) async -> Bool
    let onOpenPage: @MainActor (String) -> Void

    static let none = StationLineActions(onDepart: { _ in }, onLeave: { _ in true }, onOpenPage: { _ in })
}

struct StationLinesSection: View {
    @Binding var lines: [StationLineItem]
    let otherLines: LocalizedText?
    let actions: StationLineActions
    @State private var open: Set<String>
    @Environment(\.locale) private var locale

    init(
        lines: Binding<[StationLineItem]>, otherLines: LocalizedText?, open: Set<String> = [],
        actions: StationLineActions
    ) {
        _lines = lines
        self.otherLines = otherLines
        _open = State(initialValue: open)
        self.actions = actions
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt10) {
            Text("この駅の路線")
                .jrTextStyle(.heading)
                .foregroundStyle(Color(.ink))
                .padding(.horizontal, Space.pt4)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach($lines) { $line in
                    StationLineRow(
                        line: $line,
                        isOpen: openBinding(line.id),
                        showsDivider: line.id != lines.last?.id,
                        onDepart: actions.onDepart,
                        onLeave: leave,
                        onOpenPage: actions.onOpenPage
                    )
                }
            }
            .background(Color(.surface), in: RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
            if let otherLines {
                Text(otherLines.resolved(for: locale))
                    .jrTextStyle(.caption)
                    .foregroundStyle(Color(.textSecondary))
                    .padding(.horizontal, Space.pt4)
                    .accessibilityIdentifier("station.otherLines")
            }
        }
    }

    func leave(_ id: String, for stop: LineStop) async -> Bool {
        guard let place = lines.firstIndex(where: { $0.id == id }) else { return false }
        return await actions.onLeave(StationDeparture(stop: stop, line: lines[place], place: place, openLines: open))
    }

    func openBinding(_ id: String) -> Binding<Bool> {
        Binding(get: { open.contains(id) }, set: { setOpen(id, $0) })
    }

    func setOpen(_ id: String, _ isOpen: Bool) {
        if isOpen {
            open.insert(id)
        } else {
            open.remove(id)
        }
    }
}

struct StationLineRow: View {
    @Binding var line: StationLineItem
    @Binding var isOpen: Bool
    let showsDivider: Bool
    let onDepart: @MainActor (LineStop) -> Void
    let onLeave: @MainActor (String, LineStop) async -> Bool
    let onOpenPage: @MainActor (String) -> Void
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            header
            if isOpen {
                VStack(spacing: Space.pt10) {
                    if !line.stretch.isLoop {
                        towards
                    }
                    LineStretchView(
                        lineID: line.id, color: line.color, stretch: $line.stretch, onDepart: onDepart, onLeave: leave
                    )
                    JRButton(title: "全駅と地図を見る", icon: .line, kind: .secondary, action: openPage)
                        .accessibilityLabel(Text("全駅と地図を見る、\(name)"))
                        .accessibilityIdentifier("station.line.\(line.id).page")
                }
                .padding(.horizontal, Space.pt12)
                .padding(.bottom, Space.pt14)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .overlay(alignment: .bottom) {
            if showsDivider {
                Rectangle().fill(Color(.divider)).frame(height: 1)
            }
        }
    }

    private var name: String {
        line.name.resolved(for: locale)
    }

    private var header: some View {
        HStack(spacing: Space.pt14) {
            RoundedRectangle(cornerRadius: Radius.pt3, style: .continuous)
                .fill(line.color)
                .frame(width: 6, height: 36)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.pt2) {
                Text(name)
                    .jrTextStyle(.button)
                    .foregroundStyle(Color(.ink))
                LineDirections(start: line.directions.start, end: line.directions.end)
                    .jrTextStyle(.caption)
                    .foregroundStyle(Color(.textSecondary))
            }
            Spacer(minLength: 0)
            Button(action: toggle) {
                JRIcon(resource: .chevronRight, size: Size.icon)
                    .foregroundStyle(Color(.textLabel))
                    .rotationEffect(.degrees(isOpen ? -90 : 90))
                    .frame(width: Size.hit, height: Size.hit)
                    .background(isOpen ? Color(.surfaceSunken) : .clear, in: Circle())
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("\(name)の駅"))
            .accessibilityValue(Text(isOpen ? "展開" : "折りたたみ"))
            .accessibilityIdentifier("station.line.\(line.id).toggle")
        }
        .padding(.vertical, Space.pt12)
        .padding(.leading, Space.pt16)
        .padding(.trailing, Space.pt12)
    }

    private var towards: some View {
        HStack {
            LineEnd(stop: line.directions.start, arrow: .leading)
            Spacer(minLength: Space.pt8)
            LineEnd(stop: line.directions.end, arrow: .trailing)
        }
        .jrTextStyle(.smallLabel)
        .foregroundStyle(Color(.textSecondary))
    }

    func toggle() {
        withAnimation(Motion.respecting(reduceMotion, Motion.snappy)) {
            isOpen.toggle()
        }
    }

    func openPage() {
        guard !line.stretch.isLeaving else { return }
        onOpenPage(line.id)
    }

    func leave(for stop: LineStop) async -> Bool {
        await onLeave(line.id, stop)
    }
}

struct LineEnd: View {
    let stop: LocalizedText?
    let arrow: HorizontalEdge
    @Environment(\.locale) private var locale

    var body: some View {
        if let stop {
            let name = stop.resolved(for: locale)
            switch arrow {
            case .leading: Text("← \(name)方面").accessibilityLabel(Text("\(name)方面"))
            case .trailing: Text("\(name)方面 →").accessibilityLabel(Text("\(name)方面"))
            }
        } else {
            switch arrow {
            case .leading: Text("起点")
            case .trailing: Text("終点")
            }
        }
    }
}

struct LineDirections: View {
    let start: LocalizedText?
    let end: LocalizedText?
    @Environment(\.locale) private var locale

    var body: some View {
        switch (start.map(name), end.map(name)) {
        case (.some(let first), .some(let second)): Text("\(first)・\(second)方面")
        case (.some(let only), nil), (nil, .some(let only)): Text("\(only)方面")
        case (nil, nil): Text("環状運転")
        }
    }

    private func name(_ stop: LocalizedText) -> String {
        stop.resolved(for: locale)
    }
}

#Preview("Station · Lines from here", traits: .sizeThatFitsLayout) {
    PreviewPair {
        StationLinesSection(
            lines: .constant(StationSample.lines),
            otherLines: StationFacts.otherLines(StationSample.kyoto.otherLines),
            open: ["jr-kyoto"],
            actions: .none
        )
    }
}
