import SwiftUI

struct LineWeight: Equatable {
    static let widest = 10.0
    static let thinnest = 3.5
    static let opening = (line: 8.0, pointsPerKilometer: 24.0)
    static let growth = 1.75
    static let casingShare = 1.5
    static let gap = 1.0
    static let smallestDot = 0.6
    static let close = LineWeight(line: widest)
    static let express = 4.0

    let line: Double

    init(line: Double) {
        self.line = line
    }

    init(scale: Double, latitude: Double) {
        let kilometers = 360 * TraceGeometry.metersPerDegree * cos(latitude * .pi / 180) / 1000
        let zoom = log2(scale / kilometers / Self.opening.pointsPerKilometer)
        guard zoom.isFinite else {
            line = Self.thinnest
            return
        }
        let fitting = Self.opening.line + Self.growth * zoom
        line = (min(Self.widest, max(Self.thinnest, fitting)) * 2).rounded() / 2
    }

    static var expressStroke: StrokeStyle {
        round(express)
    }

    var hasCasing: Bool {
        line > Self.thinnest
    }

    var lane: Double {
        line + Self.gap
    }

    var dot: CGFloat {
        Size.stationDot * max(Self.smallestDot, line / Self.widest)
    }

    var stroke: StrokeStyle {
        Self.round(line)
    }

    var casing: StrokeStyle {
        Self.round(line * Self.casingShare)
    }

    var linkEdge: StrokeStyle {
        Self.round(line * 0.9)
    }

    var linkCore: StrokeStyle {
        Self.round(line * 0.45)
    }

    private static func round(_ width: Double) -> StrokeStyle {
        StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
    }
}
