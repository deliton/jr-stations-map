import SwiftUI

struct DarkHeaderKey: PreferenceKey {
    static let defaultValue = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

struct ScreenChrome: ViewModifier {
    let kind: JRIconButtonKind
    @Environment(Router.self) private var router

    func body(content: Content) -> some View {
        content
            .toolbar(.hidden, for: .navigationBar)
            .overlayPreferenceValue(DarkHeaderKey.self, alignment: .topLeading) { isDark in
                JRIconButton(icon: .back, label: "戻る", kind: isDark ? .dark : kind, action: router.back)
                    .padding(.horizontal, Space.pt16)
                    .accessibilitySortPriority(1)
                    .accessibilityIdentifier("screen.back")
                    .background {
                        if isDark {
                            LightStatusBar()
                        }
                    }
            }
    }
}

extension View {
    func screenChrome(_ kind: JRIconButtonKind = .floating) -> some View {
        modifier(ScreenChrome(kind: kind))
    }
}
