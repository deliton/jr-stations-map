import CoreGraphics

struct HubSpace {
    var raisedLabel: MapCover?
    var tagSides: [MapCover] = []
}

struct MapMarks {
    static let pinHead = CGRect(x: -19, y: -MapPinLayout.pinBox.height, width: 38, height: MapPinLayout.pinBox.height)
    static let userRadius: CGFloat = 14

    let stations: [StationRecord]
    let selected: SelectedStation?
    let tagged: [String: TagSide]
    let dot: CGFloat
    var labelIsAbove = false
    var places: [MapPlaceRecord] = []
    var user: Coordinate?

    var tags: [MapCover] {
        stations.compactMap { station in tagged[station.id].map { tag(of: station, on: $0) } }
    }

    var hubSpace: HubSpace {
        let hub = stations.first { $0.id == selected?.id && $0.isShinkansenStop }
        return HubSpace(
            raisedLabel: labelIsAbove ? label.first : nil,
            tagSides: hub.map { station in TagSide.allCases.map { tag(of: station, on: $0) } } ?? []
        )
    }

    private func tag(of station: StationRecord, on side: TagSide) -> MapCover {
        let box = TagLayout.box(isHub: selected?.id == station.id, dot: dot, on: side)
        return MapCover(place: station.place, box: box, corner: Radius.pt11)
    }

    private var label: [MapCover] {
        guard let selected, let station = stations.first(where: { $0.id == selected.id }) else { return [] }
        let box = StationHub.labelBox(for: selected, above: labelIsAbove)
        return [MapCover(place: station.place, box: box, corner: Radius.pt6)]
    }

    var covers: [MapCover] {
        let pins = places.map { MapCover(place: $0.coordinate, box: Self.pinHead, corner: 15) }
        let person = user.map { [MapCover.circle($0, radius: Self.userRadius)] } ?? []
        return stations.flatMap(marks) + tags + pins + person
    }

    private func marks(_ station: StationRecord) -> [MapCover] {
        guard station.id == selected?.id else { return [.circle(station.place, radius: dot / 2)] }
        return [.circle(station.place, radius: Size.hub / 2, lift: StationHub.lift)] + label
    }
}
