import MapKit
import SwiftUI

struct LinePath: Identifiable {
    let id: String
    let lineID: String
    let color: Color
    let coordinates: [CLLocationCoordinate2D]
    let south: Double
    let north: Double
    let west: Double
    let east: Double

    init(id: String, lineID: String, color: Color, coordinates: [CLLocationCoordinate2D]) {
        self.id = id
        self.lineID = lineID
        self.color = color
        self.coordinates = coordinates
        south = coordinates.map(\.latitude).min() ?? 0
        north = coordinates.map(\.latitude).max() ?? 0
        west = coordinates.map(\.longitude).min() ?? 0
        east = coordinates.map(\.longitude).max() ?? 0
    }

    func meets(_ area: StationArea) -> Bool {
        south <= area.north && north >= area.south && west <= area.east && east >= area.west
    }
}
