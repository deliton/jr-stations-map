import CoreLocation
import SwiftUI

protocol LocationAuthorizing {
    func requestWhenInUseAuthorization()
}

extension CLLocationManager: LocationAuthorizing {}

@MainActor
final class LocationPermission {
    private let manager: LocationAuthorizing

    init(manager: LocationAuthorizing = CLLocationManager()) {
        self.manager = manager
    }

    func request() {
        manager.requestWhenInUseAuthorization()
    }
}

struct OnboardingMap: View {
    static let columns = 15
    static let rows = 14
    let isAnimated: Bool

    var body: some View {
        ZStack {
            Color(.mapBg)
            Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                ForEach(0..<Self.rows, id: \.self) { _ in
                    GridRow {
                        ForEach(0..<Self.columns, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 2).fill(Color(.mapBlock)).aspectRatio(1, contentMode: .fit)
                        }
                    }
                }
            }
            SplashMark(progress: 1).scaleEffect(1.6)
            UserLocationMarker(isAnimated: isAnimated).offset(x: 46, y: 64)
            LinearGradient(colors: [.clear, Color(.inkSurface)], startPoint: .center, endPoint: .bottom)
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

struct LocationPermissionScreen: View {
    let onDone: () -> Void
    var permission: LocationPermission?
    var isAnimated = true
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: 0) {
            if dynamicTypeSize.isAccessibilitySize {
                ScrollView { panel.padding(.top, Space.pt24) }
            } else {
                OnboardingMap(isAnimated: isAnimated)
                    .frame(maxHeight: .infinity)
                    .ignoresSafeArea(edges: .top)
                panel
            }
        }
        .background(Color(.inkSurface))
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: Space.pt20) {
            VStack(alignment: .leading, spacing: Space.pt10) {
                Text(verbatim: "駅を探そう")
                    .jrTextStyle(.jpEyebrow)
                    .foregroundStyle(Color(.historyOnDark))
                    .accessibilityHidden(true)
                Text("近くの駅を見てみよう")
                    .jrTextStyle(.titleStory)
                    .foregroundStyle(Color(.onDark))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text("位置情報を共有すると、地図はいちばん近いJRの駅から始まり、路線や歴史、訪れたい場所が見られます。アカウントは不要で、位置情報はこの端末の外に出ません。")
                    .jrTextStyle(.bodyIntro)
                    .foregroundStyle(Color(.onDarkSecondary))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .reveal(order: 1, isAnimated: isAnimated)
            VStack(spacing: Space.pt10) {
                JRButton(title: "現在地を使う", icon: .navigate, kind: .ctaLight, action: useLocation)
                    .accessibilityIdentifier("onboarding.useLocation")
                JRButton(title: "地図だけ見る", kind: .ctaOutline, action: onDone)
                    .accessibilityIdentifier("onboarding.browse")
            }
            .reveal(order: 2, isAnimated: isAnimated)
        }
        .padding(.horizontal, Space.pt24)
        .padding(.bottom, Space.pt40)
    }

    func useLocation() {
        permission?.request()
        onDone()
    }
}

#Preview("Onboarding · Location permission") {
    LocationPermissionScreen(onDone: {}, isAnimated: false)
}
