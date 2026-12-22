import Foundation

extension TraceGeometry {
    static let spikeReach = 1_500.0
    static let spikeCosine = -0.9

    static func isSpike(_ before: Coordinate, _ tip: Coordinate, _ after: Coordinate) -> Bool {
        let scale = cos(tip.latitude * .pi / 180)
        let inward = (east: (tip.longitude - before.longitude) * scale, north: tip.latitude - before.latitude)
        let outward = (east: (after.longitude - tip.longitude) * scale, north: after.latitude - tip.latitude)
        let lengths = hypot(inward.east, inward.north) * hypot(outward.east, outward.north)
        guard lengths > 0 else { return true }
        let turn = (inward.east * outward.east + inward.north * outward.north) / lengths
        return turn < spikeCosine && min(before.meters(to: tip), tip.meters(to: after)) < spikeReach
    }

    static func withoutSpikes(_ path: [Coordinate]) -> [Coordinate] {
        var clean: [Coordinate] = []
        for point in path {
            clean.append(point)
            while clean.count > 2, isSpike(clean[clean.count - 3], clean[clean.count - 2], clean[clean.count - 1]) {
                clean.remove(at: clean.count - 2)
            }
        }
        return clean
    }
}
