import SwiftUI

struct JRMetric: Identifiable, Hashable {
    let name: String
    let value: CGFloat

    var id: String { name }
}

enum JRSpacing {
    static let space2: CGFloat = 2
    static let space4: CGFloat = 4
    static let space6: CGFloat = 6
    static let space8: CGFloat = 8
    static let space10: CGFloat = 10
    static let space12: CGFloat = 12
    static let space14: CGFloat = 14
    static let space16: CGFloat = 16
    static let space20: CGFloat = 20
    static let space24: CGFloat = 24
    static let space28: CGFloat = 28
    static let space32: CGFloat = 32
    static let space40: CGFloat = 40

    static let scale = [
        JRMetric(name: "space2", value: space2), JRMetric(name: "space4", value: space4),
        JRMetric(name: "space6", value: space6),
        JRMetric(name: "space8", value: space8), JRMetric(name: "space10", value: space10),
        JRMetric(name: "space12", value: space12),
        JRMetric(name: "space14", value: space14), JRMetric(name: "space16", value: space16),
        JRMetric(name: "space20", value: space20),
        JRMetric(name: "space24", value: space24), JRMetric(name: "space28", value: space28),
        JRMetric(name: "space32", value: space32),
        JRMetric(name: "space40", value: space40),
    ]
}

enum JRRadius {
    static let radius2: CGFloat = 2
    static let radius3: CGFloat = 3
    static let radius6: CGFloat = 6
    static let radius8: CGFloat = 8
    static let radius10: CGFloat = 10
    static let radius12: CGFloat = 12
    static let radius14: CGFloat = 14
    static let radius16: CGFloat = 16
    static let radius18: CGFloat = 18
    static let radius24: CGFloat = 24

    static let scale = [
        JRMetric(name: "radius2", value: radius2), JRMetric(name: "radius3", value: radius3),
        JRMetric(name: "radius6", value: radius6),
        JRMetric(name: "radius8", value: radius8), JRMetric(name: "radius10", value: radius10),
        JRMetric(name: "radius12", value: radius12),
        JRMetric(name: "radius14", value: radius14), JRMetric(name: "radius16", value: radius16),
        JRMetric(name: "radius18", value: radius18),
        JRMetric(name: "radius24", value: radius24),
    ]
}

enum JRIconSize {
    static let xSmall: CGFloat = 12
    static let small: CGFloat = 14
    static let medium: CGFloat = 16
    static let large: CGFloat = 18
    static let xLarge: CGFloat = 20
    static let xxLarge: CGFloat = 22

    static let scale = [
        JRMetric(name: "xSmall", value: xSmall), JRMetric(name: "small", value: small),
        JRMetric(name: "medium", value: medium),
        JRMetric(name: "large", value: large), JRMetric(name: "xLarge", value: xLarge),
        JRMetric(name: "xxLarge", value: xxLarge),
    ]
}

enum JRStroke {
    static let hairline: CGFloat = 1
    static let outline: CGFloat = 1.5
    static let focus: CGFloat = 2
    static let marker: CGFloat = 2.5
    static let ring: CGFloat = 3
    static let dot: CGFloat = 4

    static let scale = [
        JRMetric(name: "hairline", value: hairline), JRMetric(name: "outline", value: outline),
        JRMetric(name: "focus", value: focus), JRMetric(name: "marker", value: marker),
        JRMetric(name: "ring", value: ring), JRMetric(name: "dot", value: dot),
    ]
}

enum JRSize {
    static let compactControl: CGFloat = 40
    static let control: CGFloat = 44
    static let locateButton: CGFloat = 48
    static let button: CGFloat = 50
    static let searchBar: CGFloat = 52
    static let largeButton: CGFloat = 54
    static let filterSegment: CGFloat = 56
    static let tile: CGFloat = 40
    static let stationDot: CGFloat = 20
    static let pinSmall: CGFloat = 30
    static let pinLarge: CGFloat = 38
    static let interchange: CGFloat = 52
    static let clearButton: CGFloat = 32

    static let scale = [
        JRMetric(name: "compactControl", value: compactControl), JRMetric(name: "control", value: control),
        JRMetric(name: "locateButton", value: locateButton), JRMetric(name: "button", value: button),
        JRMetric(name: "searchBar", value: searchBar), JRMetric(name: "largeButton", value: largeButton),
        JRMetric(name: "filterSegment", value: filterSegment), JRMetric(name: "tile", value: tile),
        JRMetric(name: "stationDot", value: stationDot), JRMetric(name: "pinSmall", value: pinSmall),
        JRMetric(name: "pinLarge", value: pinLarge), JRMetric(name: "interchange", value: interchange),
        JRMetric(name: "clearButton", value: clearButton),
    ]
}

enum JRMotion {
    static let pulse = 2.4
    static let shimmer = 1.2
    static let spin = 0.8

    static func progress(at date: Date, period: Double) -> Double {
        let elapsed = date.timeIntervalSinceReferenceDate
        return elapsed.truncatingRemainder(dividingBy: period) / period
    }
}

extension EnvironmentValues {
    @Entry var jrPausesMotion = false
}
