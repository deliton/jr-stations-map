import MapKit

enum LineDetail {
    case overview
    case close
    case near

    static let overviewSpan = 1.0
    static let nearSpan = 0.2

    var level: Int {
        switch self {
        case .overview: 0
        case .close: 10
        case .near: 14
        }
    }

    static func fitting(_ region: MKCoordinateRegion) -> LineDetail {
        switch region.span.latitudeDelta {
        case ...nearSpan: .near
        case ...overviewSpan: .close
        default: .overview
        }
    }
}
