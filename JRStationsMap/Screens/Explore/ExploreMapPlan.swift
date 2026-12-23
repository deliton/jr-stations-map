import CoreGraphics
import MapKit

struct ExploreMapFrame: Hashable {
    static let bodyHeight: CGFloat = 230
    static let stationDrop: CGFloat = 135
    static let stationBox: CGFloat = 58
    static let openMapWidth: CGFloat = 130
    static let legalBox = CGSize(width: 90, height: 20)
    static let pinBox = CGSize(width: 34, height: 40)
    static let edge: CGFloat = 4

    let width: CGFloat
    let topInset: CGFloat
    var openMapWidth = Self.openMapWidth

    var size: CGSize { CGSize(width: width, height: topInset + Self.bodyHeight) }

    var station: CGPoint { CGPoint(x: width / 2, y: topInset + Self.stationDrop) }

    var pinArea: CGRect {
        CGRect(origin: .zero, size: size)
            .insetBy(dx: Self.edge, dy: Self.edge)
            .intersection(CGRect(x: 0, y: topInset, width: width, height: Self.bodyHeight))
    }

    var occupied: [CGRect] {
        let half = Self.stationBox / 2
        return [
            CGRect(x: Space.pt16, y: topInset, width: Size.hit, height: Size.hit),
            CGRect(x: width - Space.pt16 - openMapWidth, y: topInset, width: openMapWidth, height: Size.hit),
            CGRect(
                x: 0, y: size.height - Self.legalBox.height, width: Self.legalBox.width, height: Self.legalBox.height
            ),
            CGRect(x: station.x - half, y: station.y - half, width: Self.stationBox, height: Self.stationBox),
        ]
    }

    func pin(at offset: CGSize) -> CGRect {
        CGRect(
            x: station.x + offset.width - Self.pinBox.width / 2,
            y: station.y + offset.height - Self.pinBox.height,
            width: Self.pinBox.width,
            height: Self.pinBox.height
        )
    }
}

struct ExploreMapPlan: Hashable {
    static let goal = 6
    static let alone: Double = 4
    static let close: [Double] = [2, 2.5, 3, 3.5, 4, 4.5, 5, 5.5, 6, 6.5, 7, 7.5, 8]
    static let far: [Double] = [9, 10, 11, 12, 13, 14, 16, 18, 20, 22, 24, 26, 28, 30, 32, 36, 40, 44, 48, 52]

    let frame: ExploreMapFrame
    let scale: MapScale
    let places: [PlaceSummary]

    init(station: Coordinate, places: [PlaceSummary], frame: ExploreMapFrame) {
        let walks = places.filter { $0.stops == nil }
        let options = { (steps: [Double]) in
            steps.map { step in
                let scale = MapScale(origin: station, metersPerPoint: step)
                return (scale: scale, places: Self.fitting(walks, scale: scale, frame: frame))
            }
        }
        let near = options(Self.close)
        let most = near.reduce(0) { max($0, $1.places.count) }
        let best = most > 0 ? near.first { $0.places.count == most } : options(Self.far).first { !$0.places.isEmpty }
        self.frame = frame
        self.places = best?.places ?? []
        scale = best?.scale ?? MapScale(origin: station, metersPerPoint: Self.alone)
    }

    static func fitting(_ places: [PlaceSummary], scale: MapScale, frame: ExploreMapFrame) -> [PlaceSummary] {
        var taken = frame.occupied
        var chosen: [PlaceSummary] = []
        for place in places where chosen.count < goal {
            let box = frame.pin(at: scale.offset(of: place.coordinate))
            if frame.pinArea.contains(box), !taken.contains(where: box.intersects) {
                taken.append(box)
                chosen.append(place)
            }
        }
        return chosen
    }

    var region: MKCoordinateRegion {
        let size = frame.size
        let middle = scale.coordinate(
            at: CGSize(width: size.width / 2 - frame.station.x, height: size.height / 2 - frame.station.y)
        )
        let step = scale.degreesPerPoint
        return MKCoordinateRegion(
            center: PlaceMapFrame.point(middle),
            span: MKCoordinateSpan(
                latitudeDelta: size.height * step.latitude, longitudeDelta: size.width * step.longitude
            )
        )
    }
}
