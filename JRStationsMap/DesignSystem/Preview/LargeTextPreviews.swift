import SwiftUI

struct LargeTextFrame<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.pt16)
            .background(Color(.bgPage))
            .frame(width: 375)
            .dynamicTypeSize(.accessibility3)
    }
}

#Preview("Large text · Components", traits: .sizeThatFitsLayout) {
    LargeTextFrame {
        VStack(alignment: .leading, spacing: Space.pt16) {
            StatGrid(stats: Stat.kyotoFacts)
            SegmentedControl(options: Segment.stationSections, selection: .constant("overview"))
            LineBadgeGroup(lines: RailLine.kyotoStation)
            KeyValueList(rows: KeyValue.toji)
            JRButton(title: "駅の詳細", icon: .arrowRight, kind: .primary) {}
            SearchBar {}
        }
    }
}

#Preview("Large text · Map sheet", traits: .sizeThatFitsLayout) {
    LargeTextFrame {
        MapStationSheet(selection: StationSample.selection) { _ in }
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct LargeTextMap<Sheet: View>: View {
    @ViewBuilder let sheet: () -> Sheet

    var body: some View {
        Color.clear
            .overlay(alignment: .bottom, content: sheet)
            .background(Color(.mapBg))
    }
}

#Preview("Large text · Area sheet") {
    LargeTextMap {
        if let fact = StationSample.selection.fact {
            MapAreaSheet(fact: fact, creditsOpen: true, onClose: {})
                .modifier(PullableSheet(full: 780, onClose: {}))
        }
    }
    .dynamicTypeSize(.accessibility3)
}

#Preview("Large text · Area sheet at the largest size") {
    LargeTextMap {
        if let fact = StationSample.selection.fact {
            MapAreaSheet(fact: fact, onClose: {})
                .modifier(PullableSheet(full: 780, onClose: {}))
        }
    }
    .dynamicTypeSize(.accessibility5)
}

#Preview("Large text · Station sheet at the largest size") {
    LargeTextMap {
        MapStationSheet(selection: StationSample.nearby, isNearest: true, trip: StationSample.trip) { _ in }
            .modifier(PullableSheet(full: 780, onClose: {}))
    }
    .dynamicTypeSize(.accessibility5)
}

#Preview("Large text · Onboarding") {
    LocationPermissionScreen(onDone: {}, isAnimated: false)
        .dynamicTypeSize(.accessibility3)
}

#Preview("Large text · Station") {
    StationOverview(content: StationSample.content, isAnimated: false)
        .environment(Router())
        .dynamicTypeSize(.accessibility3)
}
