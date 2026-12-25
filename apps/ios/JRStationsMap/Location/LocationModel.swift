import Observation

@MainActor
@Observable
final class LocationModel {
    private(set) var access: LocationAccess
    private(set) var fix: UserFix?
    private(set) var failures = 0
    private var isWatching = false
    @ObservationIgnored private var overdue: Task<Void, Never>?
    private let source: any LocationSource
    private let patience: Duration

    init(source: any LocationSource = CoreLocationSource(), patience: Duration = .seconds(10)) {
        self.source = source
        self.patience = patience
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
        overdue?.cancel()
        source.stop()
    }

    func receive(_ event: LocationEvent) {
        switch event {
        case .access(let access): change(to: access)
        case .fix(let fix): keep(fix)
        case .failure: failures += 1
        }
    }

    private func keep(_ fix: UserFix) {
        overdue?.cancel()
        if fix.changes(self.fix) {
            self.fix = fix
        }
    }

    private func change(to access: LocationAccess) {
        self.access = access
        if access != .allowed {
            fix = nil
            overdue?.cancel()
        }
        resume()
    }

    private func resume() {
        guard isWatching, access == .allowed else { return }
        source.start()
        expectFix()
    }

    private func expectFix() {
        overdue?.cancel()
        guard fix == nil else { return }
        overdue = Task { [weak self, patience] in
            try? await Task.sleep(for: patience)
            guard !Task.isCancelled else { return }
            self?.receive(.failure)
        }
    }
}
