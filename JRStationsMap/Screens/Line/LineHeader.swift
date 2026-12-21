import SwiftUI

struct LineSymbolMark: View {
    let symbol: String?
    let color: Color

    var body: some View {
        Group {
            if let symbol {
                Text(symbol)
                    .jrTextStyle(.heading)
                    .foregroundStyle(Color(.ink))
                    .minimumScaleFactor(0.6)
                    .padding(Space.pt4)
                    .frame(width: 48, height: 48)
                    .background(Color(.surface), in: shape)
                    .overlay { shape.strokeBorder(color, lineWidth: 5) }
            } else {
                JRIcon(resource: .line, size: Size.icon)
                    .foregroundStyle(Color(.onColored))
                    .frame(width: 48, height: 48)
                    .background(color, in: shape)
            }
        }
        .accessibilityHidden(true)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.pt12, style: .continuous)
    }
}

struct LineHeader: View {
    let profile: LineProfile
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt8) {
            HStack(alignment: .center, spacing: Space.pt12) {
                LineSymbolMark(symbol: profile.symbol, color: RailLine(profile.line).color)
                VStack(alignment: .leading, spacing: Space.pt2) {
                    Text(profile.line.name.resolved(for: locale))
                        .jrTextStyle(.titlePage)
                        .foregroundStyle(Color(.ink))
                        .accessibilityAddTraits(.isHeader)
                    Text(profile.line.name.counterpart(for: locale))
                        .jrTextStyle(.jpEyebrow)
                        .foregroundStyle(Color(.textSecondary))
                        .accessibilityHidden(true)
                }
            }
            Text(profile.line.direction.resolved(for: locale))
                .jrTextStyle(.cardTitle)
                .foregroundStyle(Color(.ink))
            HStack(spacing: Space.pt6) {
                Text("\(LineLayout.stationCount(of: profile))駅")
                Text(verbatim: "·")
                    .accessibilityHidden(true)
                Text(profile.line.operatorName.resolved(for: locale))
            }
            .jrTextStyle(.subtitle)
            .foregroundStyle(Color(.textLabel))
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct LineLinkRow: View {
    let line: LineSummary
    let detail: LocalizedText
    let identifier: String
    let onOpen: (Route) -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        Button(action: open) {
            HStack(spacing: Space.pt12) {
                LineBar(line: RailLine(line))
                VStack(alignment: .leading, spacing: Space.pt2) {
                    Text(line.name.resolved(for: locale))
                        .jrTextStyle(.resultName)
                        .foregroundStyle(Color(.ink))
                    Text(detail.resolved(for: locale))
                        .jrTextStyle(.meta)
                        .foregroundStyle(Color(.textSecondary))
                }
                Spacer(minLength: 0)
                JRIcon(resource: .chevronRight, size: Size.iconSM)
                    .foregroundStyle(Color(.textMuted))
            }
            .padding(.vertical, Space.pt10)
            .padding(.horizontal, Space.pt16)
            .contentShape(Rectangle())
        }
        .buttonStyle(SearchRowStyle())
        .accessibilityIdentifier(identifier)
    }

    func open() {
        onOpen(.line(line.id))
    }

    static func span(from: LocalizedText, to: LocalizedText) -> LocalizedText {
        LocalizedText(japanese: "\(from.japanese) → \(to.japanese)", english: "\(from.english) → \(to.english)")
    }
}

struct LineRelations: View {
    let profile: LineProfile
    let onOpen: (Route) -> Void

    var body: some View {
        let stretches = LineLayout.stretches(of: profile)
        if profile.isPopularName && !profile.sections.isEmpty {
            LineCard(title: "正式な路線") {
                ForEach(profile.sections) { section in
                    LineLinkRow(
                        line: section.line, detail: LineLinkRow.span(from: section.from, to: section.to),
                        identifier: "line.section.\(section.sequence)", onOpen: onOpen
                    )
                }
            }
        } else if !stretches.isEmpty {
            LineCard(title: "通称で呼ばれる区間") {
                ForEach(stretches) { stretch in
                    LineLinkRow(
                        line: stretch.line, detail: LineLinkRow.span(from: stretch.from.name, to: stretch.to.name),
                        identifier: "line.stretch.\(stretch.line.id)", onOpen: onOpen
                    )
                }
            }
        }
    }
}

struct LineCard<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt8) {
            Text(title)
                .jrTextStyle(.heading)
                .foregroundStyle(Color(.ink))
                .padding(.horizontal, Space.pt4)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                content
            }
            .padding(.vertical, Space.pt4)
            .background(Color(.surface), in: RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
        }
    }
}
