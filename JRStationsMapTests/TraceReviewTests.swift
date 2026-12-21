@preconcurrency import MapKit
import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
struct TraceReviewTests {
    nonisolated static let ids = [
        "Q1157044-jr-west", "Q1195820-jr-west", "Q693036-jr-east", "Q1142127-jr-west", "Q1135170-jr-west",
        "Q681190-jr-east", "Q660895-jr-central", "Q900665-jr-east", "Q1070027-jr-east", "Q1366263-jr-east",
        "Q1195170-jr-east", "Q1052671-jr-west", "Q1187520-jr-kyushu", "Q1056202-jr-east", "Q899310-jr-shikoku",
        "Q1054717-jr-east", "Q575016-jr-shikoku", "Q1151119-jr-hokkaido",
    ]

    static let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .appendingPathComponent("__Snapshots__/TraceReview")

    @Test(arguments: ids) func draw(_ id: String) async throws {
        try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        let profile = try #require(try await StationLibrary.bundled().line(id: id))
        let area = try #require(profile.trace.area)
        let view = LineTraceView(
            trace: profile.trace, area: area, color: LineColor.onMap(profile.line.colorHex), name: ""
        )
        try save(view.frame(width: 361), as: "\(id)-plain")
        let frame = TraceFrame(area: area, width: 361)
        let map = try await background(frame)
        try save(TraceOverMap(map: map, view: view, frame: frame), as: "\(id)-map")
    }

    func save(_ view: some View, as name: String) throws {
        let renderer = ImageRenderer(content: view.environment(\.locale, Locale(identifier: "en")))
        renderer.scale = 2
        let data = try #require(renderer.uiImage?.pngData())
        try data.write(to: Self.folder.appendingPathComponent("\(name).png"))
    }

    func background(_ frame: TraceFrame) async throws -> UIImage {
        let options = MKMapSnapshotter.Options()
        let visible = frame.visible
        options.region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: visible.center.latitude, longitude: visible.center.longitude),
            span: MKCoordinateSpan(
                latitudeDelta: visible.north - visible.south, longitudeDelta: visible.east - visible.west
            )
        )
        options.size = frame.size
        options.traitCollection = UITraitCollection { traits in
            traits.userInterfaceStyle = .dark
            traits.displayScale = 2
        }
        let style = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
        style.pointOfInterestFilter = .excludingAll
        options.preferredConfiguration = style
        return try await MKMapSnapshotter(options: options).start().image
    }
}

struct TraceOverMap: View {
    let map: UIImage
    let view: LineTraceView
    let frame: TraceFrame

    var body: some View {
        ZStack {
            Image(uiImage: map).accessibilityHidden(true)
            Canvas { context, size in
                var trace = view.trace
                trace.nearby = []
                let sketch = TraceSketch(trace: trace, frame: frame)
                view.drawLines(of: sketch, in: context)
                view.drawDots(of: sketch, in: context)
                view.drawNames(of: sketch, size: size, in: context)
            }
        }
        .frame(width: frame.size.width, height: frame.size.height)
        .clipShape(RoundedRectangle(cornerRadius: Radius.pt18, style: .continuous))
    }
}
