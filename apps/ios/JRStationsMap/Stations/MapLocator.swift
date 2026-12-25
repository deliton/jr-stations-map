import MapKit
import Observation
import SwiftUI

@MainActor
@Observable
final class MapLocator {
    static let reachMeters: Double = 150_000

    var position: MapCameraPosition {
        get {
            access(keyPath: \.position)
            return latest
        }
        set {
            latest = newValue
            isAhead = true
        }
    }
    let hold = MapHold()
    var notice: LocationNotice?
    private(set) var nearestID: String?
    private var openedID: String?
    private var isOpening = true
    private var isWaiting = false
    private var glide: Animation?
    @ObservationIgnored private var latest = MapCameraPosition.region(StationMapDefaults.start)
    @ObservationIgnored private var isAhead = false

    func settle() {
        guard isAhead else { return }
        move(to: latest)
    }

    private func move(to next: MapCameraPosition) {
        withMutation(keyPath: \.position) { latest = next }
        isAhead = false
    }

    func update(_ fix: UserFix?, store: (any StationStore)?, picker: MapSelectionModel) async {
        guard let fix, let store else {
            nearestID = nil
            return
        }
        guard let found = try? await store.nearestStations(to: fix.coordinate, limit: 1), !Task.isCancelled else {
            return
        }
        let station = found.first { $0.meters <= Self.reachMeters }
        nearestID = station?.id
        if isWaiting {
            await recenter(on: fix, station: station, picker: picker)
        } else if isOpening {
            await open(on: station, fix: fix, picker: picker)
        }
    }

    func locate(
        _ location: LocationModel, store: (any StationStore)?, picker: MapSelectionModel, animation: Animation?
    ) async {
        guard location.access != .denied else {
            notice = .off
            return
        }
        isWaiting = true
        glide = animation
        location.request()
        if let fix = location.fix {
            await update(fix, store: store, picker: picker)
        }
    }

    func fail() {
        guard isWaiting else { return }
        isWaiting = false
        notice = .unknown
    }

    private func recenter(on fix: UserFix, station: NearbyStation?, picker: MapSelectionModel) async {
        isWaiting = false
        isOpening = false
        guard let station else {
            notice = .far
            return
        }
        let region = MapFraming.region(
            around: fix.coordinate, showing: station.station.coordinate, accuracy: fix.accuracyMeters)
        withAnimation(glide) { move(to: .region(region)) }
        await picker.arrive(at: station.id)
    }

    private func open(on station: NearbyStation?, fix: UserFix, picker: MapSelectionModel) async {
        guard !position.positionedByUser, !picker.isTapped else {
            isOpening = false
            return
        }
        isOpening = !fix.isExact
        guard let station, station.id != openedID, openedID == nil || fix.isExact else { return }
        openedID = station.id
        let region = MapFraming.region(
            around: station.station.coordinate, showing: fix.coordinate, accuracy: fix.accuracyMeters)
        move(to: .region(region))
        await picker.arrive(at: station.id)
    }
}
