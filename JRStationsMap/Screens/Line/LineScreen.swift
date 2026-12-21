import SwiftUI

struct LineScreen: View {
    let id: String
    var isAnimated = true
    @Environment(\.stationStore) private var store

    var body: some View {
        LoadingView(
            load: { [store, id] in try await store?.line(id: id) },
            isAnimated: isAnimated,
            content: { LineShell(profile: $0, isAnimated: isAnimated) },
            placeholder: { SkeletonListCard(rows: 6).padding(Space.pt16).padding(.top, Space.pt40) }
        )
        .background(Color(.bgPage))
        .screenChrome(.square)
    }
}

struct LineShell: View {
    let profile: LineProfile
    let isAnimated: Bool
    @Environment(Router.self) private var router
    @Environment(\.locale) private var locale

    private var color: Color {
        RailLine(profile.line).color
    }

    var body: some View {
        let shape = LineTrace(profile: profile)
        ScrollView {
            VStack(alignment: .leading, spacing: Space.pt16) {
                LineHeader(profile: profile)
                    .reveal(order: 1, isAnimated: isAnimated)
                trace(shape)
                    .reveal(order: 2, isAnimated: isAnimated)
                LineRelations(profile: profile, onOpen: router.open)
                    .reveal(order: 3, isAnimated: isAnimated)
                ForEach(LineLayout.groups(of: profile)) { group in
                    LineStopList(group: group, profile: profile, onOpen: router.open)
                }
                .reveal(order: 4, isAnimated: isAnimated)
                if shape.usesShape {
                    ScreenCreditsFooter(credits: [.lineShapes])
                }
            }
            .padding(.horizontal, Space.pt16)
            .padding(.top, 64)
            .padding(.bottom, Space.pt40)
        }
        .accessibilityIdentifier("line.\(profile.line.id)")
    }

    @ViewBuilder private func trace(_ shape: LineTrace) -> some View {
        if let projection = shape.projection {
            LineTraceView(
                trace: shape, projection: projection, color: color, name: profile.line.name.resolved(for: locale)
            )
        }
    }
}

#Preview("Line · Nara Line") {
    LineShell(profile: LineSample.nara, isAnimated: false)
        .environment(Router())
        .background(Color(.bgPage))
}

#Preview("Line · Popular name") {
    LineShell(profile: LineSample.kyoto, isAnimated: false)
        .environment(Router())
        .background(Color(.bgPage))
}

#Preview("Line · Official line") {
    LineShell(profile: LineSample.tokaido, isAnimated: false)
        .environment(Router())
        .background(Color(.bgPage))
}

#Preview("Line · Branch") {
    LineShell(profile: LineSample.suigun, isAnimated: false)
        .environment(Router())
        .background(Color(.bgPage))
}

#Preview("Line · Japanese") {
    LineShell(profile: LineSample.tokaido, isAnimated: false)
        .environment(Router())
        .environment(\.locale, Locale(identifier: "ja"))
        .background(Color(.bgPage))
}
