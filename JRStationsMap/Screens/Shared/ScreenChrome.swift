import SwiftUI

struct ScreenChrome: ViewModifier {
    let kind: JRIconButtonKind
    @Environment(Router.self) private var router

    func body(content: Content) -> some View {
        ZStack(alignment: .topLeading) {
            Color.clear
                .frame(width: kind.size, height: kind.size)
                .accessibilityElement()
                .accessibilityLabel("戻る")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction(.default, router.back)
                .accessibilitySortPriority(1)
                .accessibilityIdentifier("screen.back.first")
                .padding(.horizontal, Space.pt16)
            content
            JRIconButton(icon: .back, label: "戻る", kind: kind, action: router.back)
                .padding(.horizontal, Space.pt16)
                .accessibilityIdentifier("screen.back")
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

extension View {
    func screenChrome(_ kind: JRIconButtonKind = .floating) -> some View {
        modifier(ScreenChrome(kind: kind))
    }
}
