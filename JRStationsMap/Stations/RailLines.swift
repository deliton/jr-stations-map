import MapKit
import SwiftUI

struct RailLines: MapContent {
    let lines: [LinePath]
    let lit: [ExpressPath]
    let weight: LineWeight

    var body: some MapContent {
        ShinkansenGlow(lines: lit, weight: weight)
        if weight.hasCasing {
            ForEach(local) { CasedLine(path: $0, stroke: weight.casing) }
        }
        ForEach(express) { CasedLine(path: $0, stroke: weight.expressCasing) }
        ForEach(local) { ShadedLine(path: $0, stroke: weight.stroke) }
        ForEach(express) { ShadedLine(path: $0, stroke: weight.expressStroke) }
    }

    private var local: [LinePath] {
        lines.filter { $0.kind == .conventional }
    }

    private var express: [LinePath] {
        lines.filter { $0.kind == .shinkansen }
    }
}

struct CasedLine: MapContent {
    let path: LinePath
    let stroke: StrokeStyle

    var body: some MapContent {
        MapPolyline(coordinates: path.coordinates)
            .stroke(Color(.lineCasing), style: stroke)
            .mapOverlayLevel(level: .aboveRoads)
    }
}

struct ShadedLine: MapContent {
    let path: LinePath
    let stroke: StrokeStyle

    var body: some MapContent {
        if path.shades.isEmpty {
            MapPolyline(coordinates: path.coordinates)
                .stroke(path.color, style: stroke)
                .mapOverlayLevel(level: .aboveLabels)
        } else {
            MapPolyline(coordinates: path.coordinates)
                .stroke(LinearGradient(stops: path.shades, startPoint: .leading, endPoint: .trailing), style: stroke)
                .mapOverlayLevel(level: .aboveLabels)
        }
    }
}

struct ShinkansenGlow: MapContent {
    let lines: [ExpressPath]
    let weight: LineWeight

    var body: some MapContent {
        ForEach(ShinkansenLook.glow, id: \.width) { glow in
            ForEach(lines) { path in
                MapPolyline(coordinates: path.coordinates)
                    .stroke(Color(.shinkansenGlow).opacity(glow.opacity), style: weight.expressGlow(glow))
                    .mapOverlayLevel(level: .aboveRoads)
            }
        }
    }
}

struct PlatformLinks: MapContent {
    let stations: [StationRecord]
    let weight: LineWeight

    var body: some MapContent {
        ForEach(stations) { station in
            MapPolyline(coordinates: station.link)
                .stroke(StationDot.interchange, style: weight.linkEdge)
                .mapOverlayLevel(level: .aboveLabels)
            MapPolyline(coordinates: station.link)
                .stroke(Color(.onColored), style: weight.linkCore)
                .mapOverlayLevel(level: .aboveLabels)
        }
    }
}
