import SwiftUI

struct JRIcon: View {
    let resource: ImageResource
    var size: CGFloat = Size.icon

    var body: some View {
        Image(resource)
            .resizable()
            .renderingMode(.template)
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

#Preview("Icon · Set", traits: .sizeThatFitsLayout) {
    PreviewPair { IconSetPreview() }
}
