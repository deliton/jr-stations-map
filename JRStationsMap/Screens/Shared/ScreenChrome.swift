import SwiftUI

struct ScreenChrome: ViewModifier {
    let kind: JRIconButtonKind
    @Environment(Router.self) private var router

    func body(content: Content) -> some View {
        content
            .toolbar(.hidden, for: .navigationBar)
            .overlay(alignment: .topLeading) {
                JRIconButton(icon: .back, label: "戻る", kind: kind, action: router.back)
                    .padding(.horizontal, Space.pt16)
                    .accessibilitySortPriority(1)
                    .accessibilityIdentifier("screen.back")
            }
    }
}

extension View {
    func screenChrome(_ kind: JRIconButtonKind = .floating) -> some View {
        modifier(ScreenChrome(kind: kind))
    }
}

struct ComingSoon: View {
    let title: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: Space.pt6) {
            Text(title)
                .jrTextStyle(.heading)
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
            Text("この内容は準備中です。")
                .jrTextStyle(.body)
                .foregroundStyle(Color(.textSecondary))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.pt20)
        .background(Color(.surface), in: RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("comingSoon")
    }
}
