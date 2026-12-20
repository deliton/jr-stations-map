import SwiftUI

struct YearSpan: Hashable {
    let start: Int
    var end: Int?

    var text: Text {
        if let end {
            Text("\(start, format: Self.digits)〜\(end, format: Self.digits)年")
        } else {
            Text("\(start, format: Self.digits)年")
        }
    }

    static var digits: IntegerFormatStyle<Int> {
        IntegerFormatStyle<Int>().grouping(.never)
    }
}
