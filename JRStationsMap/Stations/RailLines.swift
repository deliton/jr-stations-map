import MapKit
import SwiftUI

struct RailLines: MapContent {
    let lines: [LinePath]
    let weight: LineWeight

    var body: some MapContent {
        ShinkansenGlow(lines: express, weight: weight)
        if weight.hasCasing {
            ForEach(local) { path in
                MapPolyline(coordinates: path.coordinates)
                    .stroke(Color(.lineCasing), style: weight.casing)
            }
        }
        ForEach(local) { path in
            ShadedLine(path: path, stroke: weight.stroke)
        }
        ForEach(express) { path in
            MapPolyline(coordinates: path.coordinates)
                .stroke(Color(.lineCasing), style: weight.expressCasing)
        }
        ForEach(express) { path in
            ShadedLine(path: path, stroke: weight.expressStroke)
        }
    }

    private var local: [LinePath] {
        lines.filter { $0.kind == .conventional }
    }

    private var express: [LinePath] {
        lines.filter { $0.kind == .shinkansen }
    }
}

struct ShadedLine: MapContent {
    let path: LinePath
    let stroke: StrokeStyle

    var body: some MapContent {
        if path.shades.isEmpty {
            MapPolyline(coordinates: path.coordinates)
                .stroke(path.color, style: stroke)
        } else {
            MapPolyline(coordinates: path.coordinates)
                .stroke(LinearGradient(stops: path.shades, startPoint: .leading, endPoint: .trailing), style: stroke)
        }
    }
}

struct ShinkansenGlow: MapContent {
    let lines: [LinePath]
    let weight: LineWeight

    var body: some MapContent {
        ForEach(ShinkansenLook.glow, id: \.width) { glow in
            ForEach(lines) { path in
                MapPolyline(coordinates: path.coordinates)
                    .stroke(Color(.shinkansenGlow).opacity(glow.opacity), style: weight.expressGlow(glow))
            }
        }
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
