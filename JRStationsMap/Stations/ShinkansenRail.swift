import CoreGraphics

enum ShinkansenRail {
    static let tones = 8

    static func tone(of share: Double) -> Int {
        min(tones - 1, max(0, Int(share * Double(tones))))
    }

    static func color(_ tone: Int) -> CGColor {
        let mixed = ShinkansenSilver.onCasing((Double(tone) + 0.5) / Double(tones))
        return CGColor(srgbRed: mixed.x, green: mixed.y, blue: mixed.z, alpha: 1)
    }

    static func bands(_ routes: [[CGPoint]], share: (CGPoint) -> Double) -> [[[CGPoint]]] {
        var bands: [[[CGPoint]]] = Array(repeating: [], count: tones)
        for route in routes {
            var last: Int?
            for (start, end) in zip(route, route.dropFirst()) {
                let level = tone(of: share(start))
                if level == last {
                    bands[level][bands[level].count - 1].append(end)
                } else {
                    bands[level].append([start, end])
                    last = level
                }
            }
        }
        return bands
    }
}
