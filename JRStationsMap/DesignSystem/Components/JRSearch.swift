import SwiftUI

struct JRSearchField: View {
    @Binding var text: String
    let placeholder: String
    @FocusState private var isFocused: Bool

    init(text: Binding<String>, placeholder: String = "Search JR stations") {
        _text = text
        self.placeholder = placeholder
    }

    var body: some View {
        HStack(spacing: JRSpacing.space10) {
            TextField(placeholder, text: $text)
                .jrTextStyle(.input)
                .foregroundStyle(JRPalette.ink)
                .focused($isFocused)
                .submitLabel(.search)
                .accessibilityLabel("Search stations, lines or places")
            if !text.isEmpty {
                Button(action: JRSearchField.clearAction(for: $text)) {
                    JRIconView(icon: .close, size: JRIconSize.small)
                        .foregroundStyle(JRPalette.ink)
                        .frame(width: JRSize.clearButton, height: JRSize.clearButton)
                        .background(JRPalette.grabber, in: .circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.leading, JRSpacing.space14)
        .padding(.trailing, JRSpacing.space8)
        .frame(height: JRSize.locateButton)
        .background(JRPalette.canvas, in: .rect(cornerRadius: JRRadius.radius14))
        .overlay {
            RoundedRectangle(cornerRadius: JRRadius.radius14)
                .strokeBorder(isFocused ? JRPalette.accentBlue : JRPalette.track, lineWidth: JRStroke.focus)
        }
    }

    static func clearAction(for text: Binding<String>) -> () -> Void {
        { text.wrappedValue = "" }
    }
}

struct JRHighlight: Hashable {
    let prefix: String
    let match: String
    let suffix: String

    init(_ text: String, matching query: String) {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let range = needle.isEmpty ? nil : text.range(of: needle, options: [.caseInsensitive, .diacriticInsensitive])
        guard let range else {
            prefix = text
            match = ""
            suffix = ""
            return
        }
        prefix = String(text[..<range.lowerBound])
        match = String(text[range])
        suffix = String(text[range.upperBound...])
    }

    var attributed: AttributedString {
        var result = AttributedString(prefix)
        var highlighted = AttributedString(match)
        highlighted.font = JRTextStyle.resultMatch.font
        result.append(highlighted)
        result.append(AttributedString(suffix))
        return result
    }
}

struct JRSearchResult: Identifiable, Hashable {
    let title: String
    let japanese: String
    let icon: JRIcon
    let tint: JRColorToken
    var iconForeground = JRPalette.surface
    var lines: [JRRailLine] = []
    var meta = ""
    var distance: String?

    var id: String { title }
}

struct JRSearchResultRow: View {
    let result: JRSearchResult
    var query = ""
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: JRSpacing.space12) {
                JRIconTile(icon: result.icon, tint: result.tint, foreground: result.iconForeground, side: JRSize.tile)
                VStack(alignment: .leading, spacing: 3) {
                    titleLine
                    metaLine
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let distance = result.distance {
                    Text(distance)
                        .jrTextStyle(.chip)
                        .foregroundStyle(JRPalette.textStrong)
                }
            }
            .padding(.horizontal, JRSpacing.space16)
            .padding(.vertical, JRSpacing.space10)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private var titleLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: JRSpacing.space8) {
            Text(JRHighlight(result.title, matching: query).attributed)
                .jrTextStyle(.resultTitle)
                .foregroundStyle(JRPalette.ink)
            Text(result.japanese)
                .jrTextStyle(.japaneseLabel)
                .foregroundStyle(JRPalette.textMuted)
        }
        .lineLimit(1)
    }

    private var metaLine: some View {
        HStack(spacing: JRSpacing.space6) {
            ForEach(result.lines) { line in
                JRLineSwatch(line: line)
            }
            Text(result.meta)
                .jrTextStyle(.meta)
                .foregroundStyle(JRPalette.textMuted)
                .lineLimit(1)
        }
    }
}

#Preview {
    @Previewable @State var query = "Kyo"
    VStack(spacing: 0) {
        JRSearchField(text: $query)
            .padding()
        ForEach(JRCatalogSearch.results) { result in
            JRSearchResultRow(result: result, query: query, action: {})
        }
    }
    .background(JRPalette.surface.color)
}
