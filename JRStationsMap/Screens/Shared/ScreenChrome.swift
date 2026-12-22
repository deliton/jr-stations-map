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
