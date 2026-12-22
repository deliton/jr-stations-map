import MapKit
import SwiftUI

struct RailLines: MapContent {
    let lines: [LinePath]
    let weight: LineWeight

    var body: some MapContent {
        ForEach(lines.filter { $0.kind == .shinkansen }) { path in
            MapPolyline(coordinates: path.coordinates)
                .stroke(path.color, style: LineWeight.expressStroke)
        }
        if weight.hasCasing {
            ForEach(local) { path in
                MapPolyline(coordinates: path.coordinates)
                    .stroke(Color(.lineCasing), style: weight.casing)
            }
        }
        ForEach(local) { path in
            if path.shades.isEmpty {
                MapPolyline(coordinates: path.coordinates)
                    .stroke(path.color, style: weight.stroke)
            } else {
                MapPolyline(coordinates: path.coordinates)
                    .stroke(
                        LinearGradient(stops: path.shades, startPoint: .leading, endPoint: .trailing),
                        style: weight.stroke
                    )
            }
        }
    }

    private var local: [LinePath] {
        lines.filter { $0.kind == .conventional }
    }
}

struct PlatformLinks: MapContent {
    let stations: [StationRecord]
    let weight: LineWeight

    var body: some MapContent {
        ForEach(stations) { station in
            MapPolyline(coordinates: station.link).stroke(StationDot.interchange, style: weight.linkEdge)
            MapPolyline(coordinates: station.link).stroke(Color(.onColored), style: weight.linkCore)
        }
    }
}
