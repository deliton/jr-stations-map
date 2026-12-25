import SwiftUI

enum CalloutPlacement {
    case abovePin
    case belowPin
}

struct MapCallout: View {
    nonisolated static let width: CGFloat = 236

    let place: MapPlace
    let category: PlaceCategory
    let walkMinutes: Int?
    let placement: CalloutPlacement
    var tailOffset: CGFloat = 0
    let action: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                if placement == .belowPin {
                    tail(turned: 180)
                }
                box
                if placement == .abovePin {
                    tail(turned: 0)
                }
            }
            .frame(width: Self.width)
        }
        .buttonStyle(.plain)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.pt14, style: .continuous)
    }

    private var meta: Text {
        guard let walkMinutes else { return Text(category.title) }
        return Text("\(Text(category.title)) · 徒歩\(walkMinutes)分")
    }

    private func tail(turned degrees: Double) -> some View {
        PinTail()
            .fill(Color(place.layer.tint))
            .frame(width: 14, height: 8)
            .rotationEffect(.degrees(degrees))
            .offset(x: tailOffset)
    }

    private var box: some View {
        HStack(spacing: Space.pt10) {
            VStack(alignment: .leading, spacing: Space.pt3) {
                HStack(alignment: .firstTextBaseline, spacing: Space.pt6) {
                    Text(place.name.resolved(for: locale))
                        .jrTextStyle(.cardTitle)
                        .foregroundStyle(Color(.onDark))
                    Text(place.name.counterpart(for: locale))
                        .jrTextStyle(.jpLabel)
                        .foregroundStyle(Color(.onDarkMuted))
                }
                .lineLimit(1)
                HStack(spacing: Space.pt6) {
                    Circle()
                        .fill(Color(place.layer.tint))
                        .frame(width: 8, height: 8)
                    meta
                        .jrTextStyle(.meta)
                        .foregroundStyle(Color(.onDarkSecondary))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            JRIcon(resource: .arrowRight, size: Size.iconSM)
                .foregroundStyle(Color(place.layer.onTint))
                .frame(width: 32, height: 32)
                .background(
                    Color(place.layer.tint), in: RoundedRectangle(cornerRadius: Radius.pt10, style: .continuous)
                )
        }
        .padding(.vertical, Space.pt10)
        .padding(.leading, Space.pt12)
        .padding(.trailing, Space.pt10)
        .background(Color(.inkSurface), in: shape)
        .overlay(shape.strokeBorder(Color(place.layer.tint), lineWidth: 1.5))
        .jrShadow(.callout)
    }
}

#Preview("MapCallout · Above pin", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) {
        MapCallout(place: .toji, category: .temple, walkMinutes: 15, placement: .abovePin) {}
    }
}

#Preview("MapCallout · Below pin", traits: .sizeThatFitsLayout) {
    PreviewPair(ground: .map) {
        MapCallout(place: .kyotoTower, category: .view, walkMinutes: 1, placement: .belowPin) {}
    }
}
