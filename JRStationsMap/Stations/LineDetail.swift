import MapKit

enum LineDetail: String {
    case overview
    case close

    static let switchSpan = 1.0

    var zoom: Double {
        switch self {
        case .overview: 0
        case .close: 10
        }
    }

    static func fitting(_ region: MKCoordinateRegion) -> LineDetail {
        region.span.latitudeDelta > switchSpan ? .overview : .close
    }
}
