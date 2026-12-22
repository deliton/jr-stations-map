import SwiftUI

enum PreviewGround {
    case page
    case surface
    case map
    case ink

    var color: ColorResource {
        switch self {
        case .page: .bgPage
        case .surface: .surface
        case .map: .mapBg
        case .ink: .inkSurface
        }
    }
}

struct PreviewPair<Content: View>: View {
    var ground: PreviewGround = .page
    var width: CGFloat = 375
    var inset: CGFloat = Space.pt16
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
                content()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(inset)
                    .background(Color(ground.color))
                    .environment(\.colorScheme, scheme)
            }
        }
        .frame(width: width)
        .environment(\.holdsMotion, true)
    }
}
