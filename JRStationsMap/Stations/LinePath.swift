import MapKit
import SwiftUI

struct LinePath: Identifiable {
    let id: String
    let lineID: String
    let color: Color
    let coordinates: [CLLocationCoordinate2D]
    var lanes: [LaneMark] = []
    var kind = LineKind.conventional
    var shades: [Gradient.Stop] = []

    func spread(_ spread: LaneSpread) -> LinePath {
        guard !lanes.isEmpty else { return self }
        return LinePath(
            id: "\(id) \(spread.spacing)",
            lineID: lineID,
            color: color,
            coordinates: spread.apply(coordinates, lanes: lanes),
            kind: kind,
            shades: shades
        )
    }
}
