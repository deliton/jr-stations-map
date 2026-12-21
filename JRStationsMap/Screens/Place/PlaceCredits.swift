import SwiftUI

enum PhotoCredits {
    struct Key: Hashable {
        let author: String
        let license: String
        let source: URL?
    }

    static func unique(_ photos: [Photo]) -> [Photo] {
        var seen: Set<Key> = []
        return photos.filter { seen.insert(Key(author: $0.author, license: $0.license, source: $0.sourceURL)).inserted }
    }
}

enum PlaceDataCredit {
    static let openStreetMap = URL(string: "https://www.openstreetmap.org/copyright")

    static func link(for source: String?) -> URL? {
        source == "openstreetmap" ? openStreetMap : nil
    }
}

struct PlaceCredits: View {
    let place: PlaceDetail
    let onOpen: (Route) -> Void

    var hasCredits: Bool {
        !place.photos.isEmpty || !place.sources.isEmpty || PlaceDataCredit.link(for: place.dataSource) != nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt8) {
            Rectangle().fill(Color(.divider)).frame(height: 1)
            if hasCredits {
                Text("写真と文章の出典")
                    .jrTextStyle(.label)
                    .accessibilityAddTraits(.isHeader)
            }
            ForEach(PhotoCredits.unique(place.photos)) { photo in
                PhotoCredit(photo: photo)
            }
            ForEach(place.sources, id: \.id) { source in
                SourceCredit(source: source)
            }
            if let url = PlaceDataCredit.link(for: place.dataSource) {
                Link("場所のデータ：© OpenStreetMap contributors（ODbL）", destination: url)
                    .accessibilityIdentifier("place.credit.osm")
            }
            CreditsButton(kind: .chip, onOpen: onOpen)
                .accessibilityIdentifier("place.credits")
                .padding(.top, Space.pt4)
        }
        .jrTextStyle(.smallLabel)
        .foregroundStyle(Color(.textSecondary))
        .tint(Color(.textSecondary))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("place.creditsSection")
    }
}
