import CoreGraphics

struct MapMarks {
    static let pinHead = CGRect(x: -19, y: -MapPinLayout.pinBox.height, width: 38, height: MapPinLayout.pinBox.height)
    static let userRadius: CGFloat = 14

    let stations: [StationRecord]
    let selected: SelectedStation?
    let tagged: Set<String>
    let dot: CGFloat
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

    var covers: [MapCover] {
        let pins = places.map { MapCover(place: $0.coordinate, box: Self.pinHead, corner: 15) }
        let person = user.map { [MapCover.circle($0, radius: Self.userRadius)] } ?? []
        return stations.flatMap(marks) + tags + pins + person
    }

    private func marks(_ station: StationRecord) -> [MapCover] {
        guard selected?.id == station.id else { return [.circle(station.place, radius: dot / 2)] }
        let name = CGRect(
            x: -MapPinLayout.nameSize.width / 2, y: StationHub.labelTop, width: MapPinLayout.nameSize.width,
            height: StationHubLabel.height
        )
        return [
            .circle(station.place, radius: Size.hub / 2, lift: StationHub.lift),
            MapCover(place: station.place, box: name, corner: Radius.pt6),
        ]
    }
}
