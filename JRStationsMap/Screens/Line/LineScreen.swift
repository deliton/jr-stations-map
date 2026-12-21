import SwiftUI

struct LineScreen: View {
    let id: String
    var isAnimated = true
    @Environment(\.stationStore) private var store

    var body: some View {
        LoadingView(
            load: { [store, id] in try await store?.line(id: id) },
            isAnimated: isAnimated,
            content: { LineShell(profile: $0) },
            placeholder: { SkeletonListCard(rows: 6).padding(Space.pt16).padding(.top, Space.pt40) }
        )
        .background(Color(.bgPage))
        .screenChrome(.square)
    }
}

struct LineShell: View {
    let profile: LineProfile
    @Environment(Router.self) private var router
    @Environment(\.locale) private var locale

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.pt12) {
                LineBadge(line: RailLine(profile.line))
                Text(profile.line.direction.resolved(for: locale))
                    .jrTextStyle(.titlePage)
                    .foregroundStyle(Color(.ink))
                    .accessibilityAddTraits(.isHeader)
                Text(profile.line.operatorName.resolved(for: locale))
                    .jrTextStyle(.subtitle)
                    .foregroundStyle(Color(.textLabel))
                LazyVStack(spacing: 0) {
                    ForEach(profile.stops) { stop in
                        LineStopRow(stop: stop, color: RailLine(profile.line).color, onOpen: router.open)
                    }
                }
                .background(Color(.surface), in: RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
            }
            .padding(.horizontal, Space.pt16)
            .padding(.top, 64)
            .padding(.bottom, Space.pt40)
        }
        .accessibilityIdentifier("line.\(profile.line.id)")
    }
}

struct LineStopRow: View {
    let stop: LineStop
    let color: Color
    let onOpen: (Route) -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        Button(action: select) {
            HStack(spacing: Space.pt14) {
                Circle()
                    .strokeBorder(color, lineWidth: 4)
                    .frame(width: 16, height: 16)
                VStack(alignment: .leading, spacing: Space.pt2) {
                    Text(stop.station.name.resolved(for: locale))
                        .jrTextStyle(.resultName)
                        .foregroundStyle(Color(.ink))
                    Text(stop.station.name.counterpart(for: locale))
                        .jrTextStyle(.jpCaption)
                        .foregroundStyle(Color(.textSecondary))
                }
                Spacer(minLength: 0)
                if let code = stop.code {
                    Text(code)
                        .jrTextStyle(.captionStrong)
                        .foregroundStyle(Color(.textLabel))
                }
            }
            .padding(.vertical, Space.pt10)
            .padding(.horizontal, Space.pt16)
            .contentShape(Rectangle())
        }
        .buttonStyle(SearchRowStyle())
        .accessibilityIdentifier("line.stop.\(stop.station.id)")
    }

    func select() {
        onOpen(.station(stop.station.id))
    }
}

#Preview("Line · Nara Line") {
    LineShell(profile: PreviewData.naraLine)
        .environment(Router())
}
