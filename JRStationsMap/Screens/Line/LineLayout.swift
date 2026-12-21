import Foundation

enum LineGroupKind: Hashable {
    case main
    case branch(LocalizedText?)
    case part(Int)
}

struct LineStopGroup: Identifiable, Hashable {
    let id: String
    let kind: LineGroupKind
    let stops: [LineStop]
}

struct CoveredStretch: Identifiable, Hashable {
    let line: LineSummary
    let start: StationSummary
    let end: StationSummary

    var id: String { "\(line.id) \(start.id)" }
}

enum LineLayout {
    static let mainID = "main"

    static func groups(of profile: LineProfile) -> [LineStopGroup] {
        let members = Dictionary(grouping: profile.stops) { $0.branch ?? mainID }
        var seen = Set<String>()
        let order = profile.stops.map { $0.branch ?? mainID }.filter { seen.insert($0).inserted }
        let keys = order.filter { $0 == mainID } + order.filter { $0 != mainID }
        return keys.compactMap { key in
            members[key].map { LineStopGroup(id: key, kind: kind(of: key, names: profile.branchNames), stops: $0) }
        }
    }

    static func kind(of key: String, names: [String: LocalizedText]) -> LineGroupKind {
        if key == mainID {
            return .main
        }
        if key.hasPrefix("part-"), let number = Int(key.dropFirst("part-".count)) {
            return .part(number)
        }
        return .branch(names[key])
    }

    static func stretches(of profile: LineProfile) -> [CoveredStretch] {
        var stretches: [CoveredStretch] = []
        var run: [LineStop] = []
        for stop in profile.stops.map(Optional.some) + [nil] {
            if let stop, let current = run.first?.coveredBy, stop.coveredBy == current {
                run.append(stop)
                continue
            }
            if let stretch = stretch(run, in: profile) {
                stretches.append(stretch)
            }
            run = stop.flatMap { $0.coveredBy == nil ? nil : [$0] } ?? []
        }
        return stretches
    }

    static func stretch(_ run: [LineStop], in profile: LineProfile) -> CoveredStretch? {
        guard let first = run.first, let last = run.last,
            let line = profile.covering.first(where: { $0.id == first.coveredBy })
        else { return nil }
        return CoveredStretch(line: line, start: first.station, end: last.station)
    }

    static func number(_ code: String?) -> String? {
        guard let code, !code.isEmpty else { return nil }
        return code.hasPrefix("JR-") ? String(code.dropFirst(3)) : code
    }

    static func stationCount(of profile: LineProfile) -> Int {
        Set(profile.stops.map(\.station.id)).count
    }
}
