import SwiftUI

enum AppPage: String, CaseIterable, Identifiable {
    case privacy
    case support

    static let site = "https://deliton.github.io/jr-stations-map/"

    var id: String { rawValue }

    var title: LocalizedStringKey {
        switch self {
        case .privacy: "プライバシーポリシー"
        case .support: "サポート"
        }
    }

    func path(for locale: Locale) -> String {
        LocalizedText(japanese: "ja/\(rawValue)/", english: "en/\(rawValue)/").resolved(for: locale)
    }

    func url(for locale: Locale) -> URL? {
        URL(string: Self.site + path(for: locale))
    }
}

struct AppPageRow: View {
    let page: AppPage
    let onOpen: (URL) -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        Button {
            open(in: locale)
        } label: {
            HStack(spacing: Space.pt14) {
                Text(page.title)
                    .jrTextStyle(.button)
                    .frame(maxWidth: .infinity, alignment: .leading)
                JRIcon(resource: .chevronRight, size: Size.iconMD)
            }
            .foregroundStyle(Color(.ink))
            .padding(.vertical, Space.pt14)
            .padding(.horizontal, Space.pt16)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isLink)
        .accessibilityIdentifier("about.\(page.rawValue)")
    }

    func open(in locale: Locale) {
        guard let url = page.url(for: locale) else { return }
        onOpen(url)
    }
}

struct AppPageList: View {
    let onOpen: (URL) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(AppPage.allCases) { page in
                AppPageRow(page: page, onOpen: onOpen)
                    .overlay(alignment: .bottom) {
                        if page != AppPage.allCases.last {
                            Rectangle().fill(Color(.divider)).frame(height: 1)
                        }
                    }
            }
        }
        .background(Color(.surface))
        .clipShape(RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
    }
}
