import SwiftUI

struct RootView: View {
    @State private var model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(model: AppModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        ZStack {
            switch model.phase {
            case .splash:
                SplashView().transition(.opacity)
            case .onboarding:
                LocationPermissionScreen(onDone: model.finishOnboarding, permission: model.location)
                    .transition(.screen)
            case .ready:
                AppNavigation(router: model.router, recents: model.recents).transition(.screen)
            case .failed:
                StatusMessage.failed(retry: retry)
                    .frame(maxHeight: .infinity)
                    .background(Color(.bgPage))
                    .transition(.settle)
            }
        }
        .animation(Motion.respecting(reduceMotion, Motion.screen), value: model.phase)
        .environment(\.stationStore, model.store)
        .environment(\.photoStore, model.photos)
        .task { await model.start() }
    }

    private func retry() {
        Task { await model.start() }
    }
}
