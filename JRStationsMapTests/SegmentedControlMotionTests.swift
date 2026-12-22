import Observation
import SwiftUI
import Testing
import UIKit

@testable import JRStationsMap

@MainActor
@Observable
final class SectionChoice {
    var id: String

    init(id: String) {
        self.id = id
    }
}

struct ChangingPage: View {
    static let headers: [String: CGFloat] = [
        Segment.overview.id: 120, Segment.history.id: 260, Segment.explore.id: 180,
    ]

    let options: [Segment]
    let motion: Animation
    @Bindable var choice: SectionChoice

    var body: some View {
        VStack(spacing: 0) {
            Color.yellow.frame(height: Self.headers[choice.id])
            SegmentedControl(options: options, selection: $choice.id, motion: motion)
            Color.yellow
        }
        .ignoresSafeArea()
    }
}

@MainActor
@Suite(.serialized)
struct SegmentedControlMotionTests {
    static let bar = CGRect(x: 0, y: 0, width: 393, height: Size.hit)

    @Test(arguments: [2, 3])
    func theHighlightStaysInsideTheBarAllTheWay(count: Int) {
        let rest = (0..<count).map { SegmentHighlight(position: CGFloat($0), count: count).path(in: Self.bar) }
        #expect(abs(rest[0].boundingRect.minX - Self.bar.minX) < 0.01)
        #expect(abs(rest[count - 1].boundingRect.maxX - Self.bar.maxX) < 0.01)
        for step in 0...(20 * (count - 1)) {
            var highlight = SegmentHighlight(position: 0, count: count)
            highlight.animatableData = CGFloat(step) / 20
            let frame = highlight.path(in: Self.bar).boundingRect
            #expect(Self.bar.insetBy(dx: -0.01, dy: -0.01).contains(frame))
            #expect(abs(frame.height - Self.bar.height) < 0.01)
            #expect(abs(frame.width - rest[0].boundingRect.width) < 0.01)
        }
    }

    @Test(arguments: [
        ([Segment.overview.id, Segment.history.id, Segment.explore.id], Segment.history.id),
        ([Segment.explore.id, Segment.history.id, Segment.overview.id], Segment.overview.id),
        ([Segment.overview.id, Segment.explore.id], Segment.explore.id),
    ])
    func theHighlightSlidesSidewaysWhileTheHeaderChangesHeight(ids: [String], target: String) async throws {
        let options = Segment.stationSections.filter { ids.contains($0.id) }
        let choice = SectionChoice(id: ids[0])
        let window = try Host.show(ChangingPage(options: options, motion: .linear(duration: 2), choice: choice))
        try await Host.settle()
        let before = Self.picture(of: window)
        choice.id = target
        var pictures: [UIImage] = []
        for _ in 0..<12 {
            try await Task.sleep(for: .milliseconds(100))
            pictures.append(Self.picture(of: window))
        }
        try await Task.sleep(for: .seconds(2))
        let start = try #require(Self.highlight(in: before))
        let end = try #require(Self.highlight(in: Self.picture(of: window)))
        let frames = pictures.compactMap { Self.highlight(in: $0) }
        let between = frames.filter { abs($0.midX - start.midX) > 5 && abs($0.midX - end.midX) > 5 }
        #expect(between.count >= 3, "positions \(frames.map(\.midX)) from \(start.midX) to \(end.midX)")
        for frame in between {
            #expect(abs(frame.minY - end.minY) <= 1, "top \(frame.minY), bar at \(end.minY)")
            #expect(abs(frame.maxY - end.maxY) <= 1, "bottom \(frame.maxY), bar at \(end.maxY)")
            #expect((min(start.midX, end.midX)...max(start.midX, end.midX)).contains(frame.midX))
        }
        window.isHidden = true
    }

    static func picture(of window: UIWindow) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.preferredRange = .standard
        let area = CGRect(x: 0, y: 0, width: window.bounds.width, height: 340)
        return UIGraphicsImageRenderer(bounds: area, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
    }

    static func highlight(in image: UIImage) -> CGRect? {
        guard let picture = image.cgImage, let data = picture.dataProvider?.data as Data? else { return nil }
        let bytes = [UInt8](data)
        let step = picture.bitsPerPixel / 8
        var dark: [CGPoint] = []
        for row in 0..<picture.height {
            for column in 0..<picture.width {
                let pixel = row * picture.bytesPerRow + column * step
                if max(bytes[pixel], bytes[pixel + 1], bytes[pixel + 2]) < 40 {
                    dark.append(CGPoint(x: column, y: row))
                }
            }
        }
        return bounds(of: dark)
    }

    static func bounds(of points: [CGPoint]) -> CGRect? {
        let columns = points.map(\.x)
        let rows = points.map(\.y)
        guard let left = columns.min(), let right = columns.max(), let top = rows.min(), let bottom = rows.max() else {
            return nil
        }
        return CGRect(x: left, y: top, width: right - left + 1, height: bottom - top + 1)
    }
}
