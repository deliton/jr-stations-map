import SwiftUI

struct ScreenChromeKey: PreferenceKey {
    static let defaultValue: JRIconButtonKind? = nil

    static func reduce(value: inout JRIconButtonKind?, nextValue: () -> JRIconButtonKind?) {
        value = nextValue() ?? value
    }
}

struct ScreenChrome: ViewModifier {
    let kind: JRIconButtonKind
    @Environment(Router.self) private var router

    func body(content: Content) -> some View {
        content
            .toolbar(.hidden, for: .navigationBar)
            .overlayPreferenceValue(ScreenChromeKey.self, alignment: .topLeading) { preferred in
                JRIconButton(icon: .back, label: "戻る", kind: preferred ?? kind, action: router.back)
                    .padding(.horizontal, Space.pt16)
                    .accessibilityIdentifier("screen.back")
            }
    }
}

extension View {
    func screenChrome(_ kind: JRIconButtonKind = .floating) -> some View {
        modifier(ScreenChrome(kind: kind))
    }
}
