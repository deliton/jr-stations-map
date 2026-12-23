import SwiftUI

struct RootView: View {
    @State private var model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    init(model: AppModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        ZStack {
            switch model.phase {
            case .splash:
                SplashView().transition(.opacity)
            case .onboarding:
                LocationPermissionScreen(onDone: model.finishOnboarding, location: model.location)
                    .transition(.screen)
            case .ready:
                AppNavigation(router: model.router, recents: model.recents).transition(.screen)
            case .failed:
                StatusMessage.failed(retry: model.retry)
                    .frame(maxHeight: .infinity)
                    .background(Color(.bgPage))
                    .transition(.settle)
            }
        }
        .animation(Motion.respecting(reduceMotion, Motion.screen), value: model.phase)
        .environment(\.stationStore, model.store)
        .environment(\.photoStore, model.photos)
        .environment(model.photoRetry)
        .environment(model.location)
        .onChange(of: scenePhase) { _, phase in sceneChanged(to: phase) }
        .task {
            model.photoRetry.watch()
            await model.start()
        }
    }

    func sceneChanged(to phase: ScenePhase) {
        if phase == .active {
            model.photoRetry.again()
        }
    }
}
