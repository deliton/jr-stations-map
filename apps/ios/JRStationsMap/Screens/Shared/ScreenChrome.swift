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
                .overlayPreferenceValue(DarkHeaderKey.self, alignment: .topLeading) { isDark in
                    JRIconButton(icon: .back, label: "戻る", kind: isDark ? .dark : kind, action: router.back)
                        .padding(.horizontal, Space.pt16)
                        .accessibilityIdentifier("screen.back")
                        .background {
                            if isDark {
                                LightStatusBar()
                            }
                        }
                }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

extension View {
    func screenChrome(_ kind: JRIconButtonKind = .floating) -> some View {
        modifier(ScreenChrome(kind: kind))
    }
}
