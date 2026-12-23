import Network
import Observation

@MainActor
@Observable
final class PhotoRetry {
    private(set) var round = 0
    @ObservationIgnored private var isOnline = true
    @ObservationIgnored private var monitor: NWPathMonitor?

    func watch() {
        guard monitor == nil else { return }
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { [weak self] path in
            let isOnline = path.status == .satisfied
            MainActor.assumeIsolated { self?.connectionChanged(isOnline: isOnline) }
        }
        monitor.start(queue: .main)
        self.monitor = monitor
    }

    func connectionChanged(isOnline: Bool) {
        if isOnline, !self.isOnline {
            again()
        }
        self.isOnline = isOnline
    }

    func again() {
        round += 1
    }
}
