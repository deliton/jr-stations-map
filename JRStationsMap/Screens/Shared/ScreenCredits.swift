import SwiftUI

struct ScreenCredits: Hashable {
    static let openStreetMapPrefix = "osm:"
    static let openStreetMapCopyright = URL(string: "https://www.openstreetmap.org/copyright")
    static let openDatabaseLicense = URL(string: "https://opendatacommons.org/licenses/odbl/1-0/")
    static let lineShapesLicense = URL(string: "https://creativecommons.org/licenses/by/4.0/")

    let photos: [Photo]
    let sources: [TextSource]
    let openStreetMap: Bool
    let lineShapes: Bool

    init(
        photos: [Photo] = [], sources: [TextSource] = [], places: [PlaceSummary] = [], openStreetMap: Bool = false,
        lineShapes: Bool = false
    ) {
        self.photos = Self.unique(photos + places.compactMap(\.photo), key: Self.key)
        self.sources = Self.unique(sources) { $0.url?.absoluteString ?? $0.title }
        self.openStreetMap = openStreetMap || places.contains { $0.id.hasPrefix(Self.openStreetMapPrefix) }
        self.lineShapes = lineShapes
    }

    var isEmpty: Bool {
        photos.isEmpty && sources.isEmpty && !openStreetMap && !lineShapes
    }

    var lines: [CreditLine] {
        let photoLines = photos.map { CreditLine(photo: $0) }
        let textLines = sources.map { CreditLine(source: $0) }
        let data = [openStreetMap ? CreditLine.openStreetMap : nil, lineShapes ? CreditLine.lineShapes : nil]
        return photoLines + textLines + data.compactMap { $0 }
    }

    static func key(_ photo: Photo) -> String {
        [photo.author, photo.license, photo.sourceURL?.absoluteString ?? ""].joined(separator: "|")
    }

    static func unique<Item, Key: Hashable>(_ items: [Item], key: (Item) -> Key) -> [Item] {
        var seen = Set<Key>()
        return items.filter { seen.insert(key($0)).inserted }
    }
}

struct CreditLine: Identifiable, Hashable {
    enum Kind: String {
        case photo
        case text
        case openStreetMap
        case lineShapes
    }

    let id: String
    let kind: Kind
    let name: AttributedString
    let license: AttributedString

    init(photo: Photo) {
        id = "photo." + ScreenCredits.key(photo)
        kind = .photo
        name = AttributedString(photo.author)
        license = Self.link(Self.unbroken(photo.license), to: photo.sourceURL)
    }

    init(source: TextSource) {
        id = "text." + (source.url?.absoluteString ?? source.title)
        kind = .text
        name = Self.link(source.title, to: source.url)
        license = Self.link(Self.unbroken(source.license), to: source.licenseURL)
    }

    init(id: String, kind: Kind, name: AttributedString, license: AttributedString) {
        self.id = id
        self.kind = kind
        self.name = name
        self.license = license
    }

    static let openStreetMap = CreditLine(
        id: "openStreetMap",
        kind: .openStreetMap,
        name: link("© OpenStreetMap contributors", to: ScreenCredits.openStreetMapCopyright),
        license: link("ODbL", to: ScreenCredits.openDatabaseLicense)
    )

    static let lineShapes = CreditLine(
        id: "lineShapes",
        kind: .lineShapes,
        name: AttributedString("「国土数値情報（鉄道データ）」（国土交通省）"),
        license: link(unbroken("CC BY 4.0"), to: ScreenCredits.lineShapesLicense)
    )

    static func unbroken(_ text: String) -> String {
        text.replacingOccurrences(of: " ", with: "\u{00A0}").replacingOccurrences(of: "-", with: "-\u{2060}")
    }

    static func link(_ text: String, to url: URL?) -> AttributedString {
        var string = AttributedString(text)
        if let url {
            string[AttributeScopes.FoundationAttributes.LinkAttribute.self] = url
            string[AttributeScopes.SwiftUIAttributes.UnderlineStyleAttribute.self] = .single
        }
        return string
    }
}

struct CreditsFooter: View {
    let credits: ScreenCredits
    @State private var isOpen: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(credits: ScreenCredits, isOpen: Bool = false) {
        self.credits = credits
        _isOpen = State(initialValue: isOpen)
    }

    var body: some View {
        if !credits.isEmpty {
            VStack(alignment: .leading, spacing: Space.pt4) {
                Button(action: toggle) {
                    CreditsToggleLabel(isOpen: isOpen)
                }
                .buttonStyle(.plain)
                .accessibilityValue(Text(isOpen ? "開いています" : "閉じています"))
                .accessibilityIdentifier("screenCredits.toggle")
                if isOpen {
                    CreditList(lines: credits.lines)
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.pt4)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("screenCredits")
        }
    }

    func toggle() {
        withAnimation(Motion.respecting(reduceMotion, Motion.snappy)) { isOpen.toggle() }
    }
}

struct CreditsToggleLabel: View {
    let isOpen: Bool

    var body: some View {
        HStack(spacing: Space.pt6) {
            Text("出典")
                .jrTextStyle(.captionStrong)
            JRIcon(resource: .chevronRight, size: Size.iconXS)
                .rotationEffect(.degrees(isOpen ? -90 : 90))
            Spacer(minLength: 0)
        }
        .foregroundStyle(Color(.textSecondary))
        .frame(minHeight: Size.hit)
        .contentShape(Rectangle())
    }
}

struct CreditList: View {
    let lines: [CreditLine]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt6) {
            ForEach(lines) { line in
                HStack(alignment: .firstTextBaseline, spacing: Space.pt6) {
                    Text(verbatim: "•")
                        .accessibilityHidden(true)
                    CreditLineText(line: line)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("credit.\(line.kind.rawValue)")
                }
            }
        }
        .jrTextStyle(.meta)
        .foregroundStyle(Color(.textSecondary))
        .tint(Color(.textSecondary))
        .padding(.bottom, Space.pt8)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenCredits.list")
    }
}

struct CreditLineText: View {
    let line: CreditLine

    var body: some View {
        switch line.kind {
        case .photo:
            Text("写真：\(line.name) · \(line.license)")
        case .text:
            Text("文章：ウィキペディア「\(line.name)」の要約 · \(line.license)")
        case .openStreetMap:
            Text("場所のデータ：\(line.name)（\(line.license)）")
        case .lineShapes:
            Text("路線の形：\(line.name)を加工 · \(line.license)")
        }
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
        sources: [StationSample.source, StationSample.source, HistorySample.stationSource],
        places: ExploreSample.walking.map { ExploreSample.place($0) }
    )
}

#Preview("Credits · Collapsed", traits: .sizeThatFitsLayout) {
    PreviewPair {
        CreditsFooter(credits: CreditsSample.all)
    }
}

#Preview("Credits · Open", traits: .sizeThatFitsLayout) {
    PreviewPair {
        CreditsFooter(credits: CreditsSample.all, isOpen: true)
    }
}

#Preview("Credits · Open, Japanese", traits: .sizeThatFitsLayout) {
    PreviewPair {
        CreditsFooter(credits: CreditsSample.all, isOpen: true)
    }
    .japanese()
}

#Preview("Credits · Each screen, open", traits: .sizeThatFitsLayout) {
    PreviewPair {
        VStack(alignment: .leading, spacing: Space.pt16) {
            CreditsFooter(credits: StationSample.content.credits(for: Segment.overview.id), isOpen: true)
            CreditsFooter(credits: StationSample.content.credits(for: Segment.history.id), isOpen: true)
            CreditsFooter(credits: ScreenCredits(places: ExploreSample.kyoto), isOpen: true)
            CreditsFooter(credits: PlaceSample.place.credits, isOpen: true)
            CreditsFooter(credits: ScreenCredits(lineShapes: true), isOpen: true)
        }
    }
}
