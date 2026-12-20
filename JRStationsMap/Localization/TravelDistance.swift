import SwiftUI

enum TravelDistance: Hashable {
    case meters(Double)
    case roughKilometers(Double)
    case walk(minutes: Int)
    case inStation
    case stops(Int)

    var text: Text {
        switch self {
        case .meters(let value):
            Text(Measurement(value: value, unit: UnitLength.meters), format: Self.lengthStyle)
        case .roughKilometers(let value):
            Text("約\(Measurement(value: value, unit: UnitLength.kilometers), format: Self.lengthStyle)")
        case .walk(let minutes):
            Text("\(minutes)分")
        case .inStation:
            Text("駅構内")
        case .stops(let count):
            Text("\(count)駅先")
        }
    }

    static var lengthStyle: Measurement<UnitLength>.FormatStyle {
        Measurement<UnitLength>.FormatStyle(width: .abbreviated, usage: .asProvided)
    }
}
