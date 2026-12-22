import MapKit
import Observation
import SwiftUI

struct NearestStationLabel: Equatable {
    let stationID: String
    let distance: TravelDistance?
}

@MainActor
@Observable
final class MapLocator {
    static let reachMeters: Double = 150_000

    var position: MapCameraPosition
    var notice: LocationNotice?
    private(set) var nearest: NearestStationLabel?
    private var isMovedByHand = false
    private var openedID: String?
    private var isOpening = true
    private var isWaiting = false
    private var glide: Animation?

    init() {
        position = .region(StationMapDefaults.start)
    }

    var isMovedByUser: Bool {
        isMovedByHand || position.positionedByUser
    }

    func moveByHand() {
        isMovedByHand = true
    }

    func update(_ fix: UserFix?, store: (any StationStore)?, picker: MapSelectionModel) async {
        guard let fix, let store else {
            nearest = nil
            return
        }
        guard let found = try? await store.nearestStations(to: fix.coordinate, limit: 1), !Task.isCancelled else {
            return
        }
        let station = found.first { $0.meters <= Self.reachMeters }
        nearest = station.map {
            NearestStationLabel(stationID: $0.id, distance: TravelDistance.from(fix, to: $0.station.coordinate))
        }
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
        withAnimation(glide) { aim(at: region) }
        await picker.arrive(at: station.id)
    }

    private func open(on station: NearbyStation?, fix: UserFix, picker: MapSelectionModel) async {
        guard !isMovedByUser, !picker.isPinned else {
            isOpening = false
            return
        }
        isOpening = !fix.isExact
        guard let station, station.id != openedID else { return }
        openedID = station.id
        aim(
            at: MapFraming.region(
                around: station.station.coordinate, showing: fix.coordinate, accuracy: fix.accuracyMeters))
        await picker.arrive(at: station.id)
    }

    private func aim(at region: MKCoordinateRegion) {
        isMovedByHand = false
        position = .region(region)
    }
}
