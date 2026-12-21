import SwiftUI

struct ScreenCredits: Hashable {
    static let openStreetMapPrefix = "osm:"
    static let openStreetMapCopyright = URL(string: "https://www.openstreetmap.org/copyright")
    static let openDatabaseLicense = URL(string: "https://opendatacommons.org/licenses/odbl/1-0/")

    let photos: [Photo]
    let sources: [TextSource]
    let openStreetMap: Bool

    init(photos: [Photo] = [], sources: [TextSource] = [], places: [PlaceSummary] = []) {
        self.photos = Self.unique(photos + places.compactMap(\.photo)) { $0.id }
        self.sources = Self.unique(sources) { $0.url?.absoluteString ?? $0.title }
        openStreetMap = places.contains { $0.id.hasPrefix(Self.openStreetMapPrefix) }
    }

    var isEmpty: Bool {
        photos.isEmpty && sources.isEmpty && !openStreetMap
    }

    var notices: [LocalizedText] {
        Self.unique(sources.map(\.notice)) { $0 }
    }

    static func unique<Item, Key: Hashable>(_ items: [Item], key: (Item) -> Key) -> [Item] {
        var seen = Set<Key>()
        return items.filter { seen.insert(key($0)).inserted }
    }
}

struct CreditsFooter: View {
    let credits: ScreenCredits

    var body: some View {
        if !credits.isEmpty {
            VStack(alignment: .leading, spacing: Space.pt4) {
                Text("出典")
                    .textCase(.uppercase)
                    .accessibilityAddTraits(.isHeader)
                if !credits.photos.isEmpty {
                    PhotoCredits(photos: credits.photos)
                }
                if !credits.sources.isEmpty {
                    TextCredits(notices: credits.notices, sources: credits.sources)
                }
                if credits.openStreetMap {
                    OpenStreetMapCredit()
                }
            }
            .jrTextStyle(.fine)
            .foregroundStyle(Color(.textSecondary))
            .tint(Color(.textSecondary))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.pt4)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("screenCredits")
        }
    }
}

struct PhotoCredits: View {
    let photos: [Photo]

    var body: some View {
        FlowLayout(spacing: Space.pt6) {
            Text("写真")
            ForEach(photos) { photo in
                PhotoCreditLink(photo: photo)
            }
            Text(verbatim: "Wikimedia Commons")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenCredits.photos")
    }
}

struct PhotoCreditLink: View {
    let photo: Photo

    var body: some View {
        let label = "\(photo.author) (\(photo.license))"
        if let source = photo.sourceURL {
            Link(destination: source) { Text(verbatim: label).underline() }
                .accessibilityIdentifier("credit.photo")
        } else {
            Text(verbatim: label)
                .accessibilityIdentifier("credit.photo")
        }
    }
}

struct TextCredits: View {
    let notices: [LocalizedText]
    let sources: [TextSource]
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt2) {
            ForEach(notices, id: \.self) { notice in
                Text(notice.resolved(for: locale))
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(sources, id: \.self) { source in
                SourceLinks(source: source)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenCredits.texts")
    }
}

struct SourceLinks: View {
    let source: TextSource

    var body: some View {
        FlowLayout(spacing: Space.pt6) {
            if let url = source.url {
                Link(destination: url) { Text(verbatim: source.title).underline() }
                    .accessibilityIdentifier("credit.article")
            } else {
                Text(verbatim: source.title)
            }
            if let url = source.historyURL {
                Link("執筆者", destination: url).underline()
                    .accessibilityIdentifier("credit.authors")
            }
            if let url = source.licenseURL {
                Link(destination: url) { Text(verbatim: source.license).underline() }
                    .accessibilityIdentifier("credit.license")
            } else {
                Text(verbatim: source.license)
            }
        }
    }
}

struct OpenStreetMapCredit: View {
    var body: some View {
        FlowLayout(spacing: Space.pt6) {
            Text("場所")
            if let url = ScreenCredits.openStreetMapCopyright {
                Link(destination: url) { Text(verbatim: "© OpenStreetMap contributors").underline() }
                    .accessibilityIdentifier("credit.openStreetMap")
            }
            if let url = ScreenCredits.openDatabaseLicense {
                Link(destination: url) { Text(verbatim: "ODbL 1.0").underline() }
                    .accessibilityIdentifier("credit.odbl")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenCredits.openStreetMap")
    }
}

enum CreditsSample {
    static let photo = Photo(
        id: "Kyoto_Station_2019.jpg",
        caption: nil,
        url: URL(fileURLWithPath: "/dev/null"),
        largeURL: nil,
        width: 960,
        height: 640,
        author: "Wikimedia Commons user",
        license: "CC BY-SA 4.0",
        sourceURL: URL(string: "https://commons.wikimedia.org/wiki/File:Kyoto_Station_2019.jpg")
    )

    static let all = ScreenCredits(
        photos: [photo, photo],
        sources: [StationSample.source, StationSample.source],
        places: ExploreSample.walking.map { ExploreSample.place($0) }
    )
}

#Preview("Credits · Footer", traits: .sizeThatFitsLayout) {
    PreviewPair {
        CreditsFooter(credits: CreditsSample.all)
    }
}

#Preview("Credits · Footer, photos only", traits: .sizeThatFitsLayout) {
    PreviewPair {
        CreditsFooter(credits: ScreenCredits(photos: [CreditsSample.photo]))
    }
}

#Preview("Credits · Footer, Japanese", traits: .sizeThatFitsLayout) {
    PreviewPair {
        CreditsFooter(credits: CreditsSample.all)
    }
    .japanese()
}
