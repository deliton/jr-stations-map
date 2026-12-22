import Observation

@MainActor
@Observable
final class LocationModel {
    private(set) var access: LocationAccess
    private(set) var fix: UserFix?
    private(set) var failures = 0
    private var isWatching = false
    private let source: any LocationSource

    init(source: any LocationSource = CoreLocationSource()) {
        self.source = source
        access = source.access
        source.onEvent = { [weak self] event in self?.receive(event) }
    }

    func request() {
        if access == .undecided {
            source.ask()
        }
        start()
    }

    func start() {
        isWatching = true
        resume()
    }

    func stop() {
        isWatching = false
        source.stop()
    }

    func receive(_ event: LocationEvent) {
        switch event {
        case .access(let access): change(to: access)
        case .fix(let fix) where fix.changes(self.fix): self.fix = fix
        case .fix: break
        case .failure: failures += 1
        }
    }

    private func change(to access: LocationAccess) {
        self.access = access
        if access != .allowed {
            fix = nil
        }
        resume()
    }

    private func resume() {
        guard isWatching, access == .allowed else { return }
        source.start()
    }
}
