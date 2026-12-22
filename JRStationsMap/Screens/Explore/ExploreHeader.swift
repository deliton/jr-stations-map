import MapKit
import SwiftUI

struct ExploreHeader: View {
    let content: StationContent
    let topInset: CGFloat
    var openMapWidth = ExploreMapFrame.openMapWidth
    var showsMap = true
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt20) {
            GeometryReader { proxy in
                map(ExploreMapFrame(width: proxy.size.width, topInset: topInset, openMapWidth: openMapWidth))
            }
            .frame(height: topInset + ExploreMapFrame.bodyHeight)
            VStack(alignment: .leading, spacing: Space.pt4) {
                Text(Self.eyebrow(for: content.detail.summary.name).resolved(for: locale))
                    .textCase(.uppercase)
                    .jrTextStyle(.eyebrow)
                    .foregroundStyle(Color(.textSecondary))
                Text("まちの見どころ")
                    .jrTextStyle(.titlePage)
                    .foregroundStyle(Color(.ink))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            .padding(.horizontal, Space.pt20)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("explore.header")
    }

    @ViewBuilder private func map(_ frame: ExploreMapFrame) -> some View {
        if showsMap && frame.width > 0 {
            ExploreMap(
                station: content.detail,
                tracks: content.tracks,
                plan: ExploreMapPlan(
                    station: content.detail.summary.coordinate, places: content.places, frame: frame
                )
            )
        } else {
            Color(.mapBg)
        }
    }

    static func eyebrow(for station: LocalizedText) -> LocalizedText {
        LocalizedText(japanese: station.japanese + "の近く", english: "Near " + station.english)
    }
}

struct ExploreMap: View {
    static let casing = StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round)
    static let stroke = StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round)

    let station: StationDetail
    let tracks: [StationTrack]
    let plan: ExploreMapPlan
    @Environment(\.locale) private var locale

    var body: some View {
        Map(position: .constant(.region(plan.region)), interactionModes: []) {
            ForEach(tracks) { track in
                MapPolyline(coordinates: track.points.map(PlaceMapFrame.point))
                    .stroke(Color(.lineCasing), style: Self.casing)
            }
            ForEach(tracks) { track in
                MapPolyline(coordinates: track.points.map(PlaceMapFrame.point))
                    .stroke(track.line.color, style: Self.stroke)
            }
            ForEach(plan.places) { place in
                Annotation(
                    place.name.resolved(for: locale), coordinate: PlaceMapFrame.point(place.coordinate),
                    anchor: .bottom
                ) {
                    MapPin(place: MapPlace(summary: place), size: .small)
                }
                .annotationTitles(.hidden)
            }
            Annotation(
                name, coordinate: PlaceMapFrame.point(station.summary.coordinate), anchor: .center
            ) {
                InterchangeHub(lines: station.lines.map { RailLine($0.line) })
            }
            .annotationTitles(.hidden)
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(name)の地図"))
        .accessibilityValue(Text(plan.places.map { $0.name.resolved(for: locale) }, format: InterchangeHub.namesStyle))
        .accessibilityIdentifier("explore.map")
    }

    private var name: String { station.summary.name.resolved(for: locale) }
}

extension MapPlace {
    init(summary: PlaceSummary) {
        let kind = PlaceKind(summary.category)
        self.init(name: summary.name, icon: kind.icon, layer: kind.layer)
    }
}

#Preview("Explore · Header without the map", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) {
        ExploreHeader(content: StationSample.content, topInset: 0, showsMap: false)
    }
}
