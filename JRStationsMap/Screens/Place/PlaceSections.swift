import MapKit
import SwiftUI

struct PlaceSection<Content: View>: View {
    let title: LocalizedStringKey
    let id: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt10) {
            Text(title)
                .jrTextStyle(.heading)
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, Space.pt4)
            content()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("place.\(id)")
    }
}

struct PlaceActions: View {
    let mapsURL: URL?
    let website: URL?
    let onOpen: (URL) -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Space.pt10) { buttons }
            VStack(spacing: Space.pt10) { buttons }
        }
    }

    @ViewBuilder private var buttons: some View {
        if mapsURL != nil {
            JRButton(title: "Googleマップで開く", icon: .pin, kind: .primary, action: openMaps)
                .accessibilityIdentifier("place.maps")
        }
        if let website {
            JRButton(title: "公式サイト", icon: .arrowRight, kind: .secondary, action: openWebsite)
                .accessibilityHint(Text(website.absoluteString))
                .accessibilityIdentifier("place.website")
        }
    }

    func openMaps() {
        mapsURL.map(onOpen)
    }

    func openWebsite() {
        website.map(onOpen)
    }
}

struct PlaceGoodToKnow: View {
    let content: PlaceContent

    var body: some View {
        let rows = PlaceFacts.goodToKnow(for: content)
        if !rows.isEmpty {
            PlaceSection(title: "知っておきたいこと", id: "goodToKnow") {
                KeyValueList(rows: rows)
            }
        }
    }
}

struct PlaceStory: View {
    let place: PlaceDetail

    var body: some View {
        if let history = place.history {
            PlaceSection(title: "歴史", id: "history") {
                TextCard(paragraphs: PlaceFacts.paragraphs(of: history))
            }
        } else if let summary = place.summary {
            PlaceSection(title: "概要", id: "summary") {
                TextCard(paragraphs: [summary])
            }
        }
    }
}

struct PlaceStationsSection: View {
    let stations: [PlaceStationItem]
    let onOpen: (Route) -> Void

    var body: some View {
        if !stations.isEmpty {
            PlaceSection(title: "最寄り駅", id: "stations") {
                VStack(spacing: Space.pt8) {
                    ForEach(stations) { item in
                        PlaceStationRow(item: item, onOpen: onOpen)
                    }
                }
            }
        }
    }
}

struct PlaceStationRow: View {
    let item: PlaceStationItem
    let onOpen: (Route) -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        Button(action: select) {
            HStack(spacing: Space.pt14) {
                RoundedRectangle(cornerRadius: Radius.pt3, style: .continuous)
                    .fill(color)
                    .frame(width: 6, height: 36)
                VStack(alignment: .leading, spacing: Space.pt2) {
                    HStack(alignment: .firstTextBaseline, spacing: Space.pt6) {
                        Text(name.resolved(for: locale)).jrTextStyle(.cardTitle)
                        Text(name.counterpart(for: locale)).jrTextStyle(.jpResult).accessibilityHidden(true)
                    }
                    .foregroundStyle(Color(.ink))
                    trip
                        .jrTextStyle(.caption)
                        .foregroundStyle(Color(.textSecondary))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                JRIcon(resource: .chevronRight, size: Size.iconMD)
                    .foregroundStyle(Color(.ink))
            }
            .padding(.vertical, Space.pt14)
            .padding(.horizontal, Space.pt16)
            .background(Color(.surface), in: RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("place.station.\(item.id)")
    }

    private var name: LocalizedText { item.link.station.name }

    private var trip: Text {
        let lines = PlaceFacts.lineSummary(item.lines).resolved(for: locale)
        if let minutes = item.link.ferryMinutes {
            return Text("\(lines) · フェリー\(minutes)分")
        }
        return Text("\(lines) · 徒歩\(item.link.walkMinutes)分")
    }

    private var color: Color {
        item.lines.first.map { RailLine($0).color } ?? Color(.lineKyoto)
    }

    func select() {
        onOpen(.station(item.id))
    }
}

struct PlaceMapCard: View {
    let place: PlaceDetail
    let stations: [PlaceStationItem]
    @Environment(\.locale) private var locale

    var body: some View {
        PlaceSection(title: "地図", id: "map") {
            Map(initialPosition: .region(region), interactionModes: []) {
                Marker(place.name.resolved(for: locale), coordinate: PlaceMapFrame.point(place.coordinate))
                    .tint(Color(.history))
                ForEach(stations) { item in
                    Marker(
                        item.link.station.name.resolved(for: locale),
                        coordinate: PlaceMapFrame.point(item.link.station.coordinate)
                    )
                    .tint(Color(.ink))
                }
            }
            .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
            .frame(height: 180)
            .clipShape(RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("\(place.name.resolved(for: locale))の地図"))
        }
    }

    var region: MKCoordinateRegion {
        PlaceMapFrame.region(around: place.coordinate, with: stations.map(\.link.station.coordinate))
    }
}

enum PlaceMapFrame {
    static let minimumSpan = 0.006

    static func point(_ coordinate: Coordinate) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }

    static func bounds(_ values: [Double]) -> (low: Double, high: Double) {
        values.reduce((low: Double.infinity, high: -Double.infinity)) { (min($0.low, $1), max($0.high, $1)) }
    }

    static func region(around center: Coordinate, with others: [Coordinate]) -> MKCoordinateRegion {
        let all = [center] + others
        let latitude = bounds(all.map(\.latitude))
        let longitude = bounds(all.map(\.longitude))
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(
                latitude: (latitude.low + latitude.high) / 2, longitude: (longitude.low + longitude.high) / 2
            ),
            span: MKCoordinateSpan(
                latitudeDelta: max((latitude.high - latitude.low) * 1.6, minimumSpan),
                longitudeDelta: max((longitude.high - longitude.low) * 1.6, minimumSpan)
            )
        )
    }
}
