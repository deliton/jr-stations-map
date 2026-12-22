import CoreGraphics

struct MapMarks {
    static let pinHead = CGRect(x: -19, y: -MapPinLayout.pinBox.height, width: 38, height: MapPinLayout.pinBox.height)
    static let userRadius: CGFloat = 14

    let stations: [StationRecord]
    let selected: SelectedStation?
    let tagged: Set<String>
    let dot: CGFloat
    var labelIsAbove = false
    var places: [MapPlaceRecord] = []
    var user: Coordinate?

    var tags: [MapCover] {
        stations.filter { tagged.contains($0.id) }.map { station in
            let isHub = selected?.id == station.id
            let box = ShinkansenTag.box(radius: isHub ? Size.hub / 2 : dot / 2)
            return MapCover(
                place: station.place, box: isHub ? box.offsetBy(dx: 0, dy: -StationHub.lift) : box,
                corner: Radius.pt11
            )
        }
    }

    var reserved: [MapCover] {
        tags + (labelIsAbove ? label : [])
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
