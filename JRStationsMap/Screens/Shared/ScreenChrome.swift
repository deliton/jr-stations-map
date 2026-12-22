import SwiftUI

struct ScreenChrome: ViewModifier {
    let kind: JRIconButtonKind
    @Environment(Router.self) private var router

    func body(content: Content) -> some View {
        ZStack(alignment: .topLeading) {
            JRIconButton(icon: .back, label: "戻る", kind: kind, action: router.back)
                .padding(.horizontal, Space.pt16)
                .accessibilityIdentifier("screen.back")
                .zIndex(1)
            content
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

extension View {
    func screenChrome(_ kind: JRIconButtonKind = .floating) -> some View {
        modifier(ScreenChrome(kind: kind))
    }
}
