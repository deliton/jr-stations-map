import SwiftUI

struct SearchBar: View {
    var placeholder: LocalizedStringKey = "JRの駅を検索"
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.pt10) {
                JRIcon(resource: .search, size: Size.icon)
                    .foregroundStyle(Color(.onFloating))
                Text(placeholder)
                    .jrTextStyle(.placeholder)
                    .foregroundStyle(Color(.onFloatingSecondary))
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Space.pt16)
            .frame(minHeight: Size.buttonLarge)
            .background(Color(.floating), in: RoundedRectangle(cornerRadius: Radius.pt16, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: Radius.pt16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(placeholder)
    }
}

struct SearchField: View {
    @Binding var text: String
    @Binding var isEditing: Bool
    var placeholder: LocalizedStringKey = "駅・路線・スポットを検索"
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: Space.pt10) {
            JRIcon(resource: .search, size: Size.icon)
                .foregroundStyle(Color(.ink))
            TextField(placeholder, text: $text, prompt: Text(placeholder).foregroundStyle(Color(.textSecondary)))
                .jrTextStyle(.input)
                .foregroundStyle(Color(.ink))
                .focused($isFocused)
                .submitLabel(.search)
                .autocorrectionDisabled()
            if !text.isEmpty {
                clearButton
            }
        }
        .padding(.leading, Space.pt14)
        .padding(.trailing, Space.pt8)
        .frame(minHeight: Size.searchField)
        .background(Color(.bgPage), in: shape)
        .overlay(shape.strokeBorder(Color(isEditing ? .accent : .surfaceSunken), lineWidth: isEditing ? 2 : 1))
        .onChange(of: isFocused, focusChanged)
        .onChange(of: isEditing, editingChanged)
    }

    func clear() {
        text = ""
    }

    private func focusChanged(_: Bool, _ focused: Bool) {
        isEditing = focused
    }

    private func editingChanged(_: Bool, _ editing: Bool) {
        isFocused = editing
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.pt14, style: .continuous)
    }

    private var clearButton: some View {
        Button(action: clear) {
            JRIcon(resource: .close, size: Size.iconXS)
                .foregroundStyle(Color(.ink))
                .frame(width: 32, height: 32)
                .background(Color(.controlSubtle), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("検索をクリア"))
    }
}

struct SearchHeader: View {
    @Binding var text: String
    @Binding var isEditing: Bool
    let onBack: () -> Void

    var body: some View {
        HStack(spacing: Space.pt8) {
            JRIconButton(icon: .back, label: "戻る", kind: .plain, action: onBack)
            SearchField(text: $text, isEditing: $isEditing)
        }
        .padding(.horizontal, Space.pt16)
        .padding(.top, Space.pt16)
        .padding(.bottom, Space.pt10)
        .background(Color(.surface))
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color(.surfaceSunken)).frame(height: 1)
        }
    }
}

#Preview("SearchBar · Idle", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) { SearchBar {} }
}

#Preview("SearchHeader · Typing", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .surface, inset: 0) { SearchHeader(text: .constant("Kyo"), isEditing: .constant(true)) {} }
}

#Preview("SearchHeader · Focused empty", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .surface, inset: 0) { SearchHeader(text: .constant(""), isEditing: .constant(true)) {} }
}

#Preview("SearchHeader · Idle", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .surface, inset: 0) { SearchHeader(text: .constant(""), isEditing: .constant(false)) {} }
}
