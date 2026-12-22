import SwiftUI
import Testing
import UIKit

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct MapHomeReviewTests {
    static let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .appendingPathComponent("__Snapshots__/MapHomeReview")

    struct Shot {
        let name: String
        let fix: Coordinate?
        var locale = "en_US"
        var isDark = false
        var size = DynamicTypeSize.large
    }

    nonisolated static let shots = [
        Shot(name: "kyoto-en", fix: Coordinate(latitude: 34.9822, longitude: 135.7580)),
        Shot(name: "kyoto-ja", fix: Coordinate(latitude: 34.9822, longitude: 135.7580), locale: "ja_JP"),
        Shot(name: "kyoto-no-location", fix: nil),
        Shot(name: "tokyo-ja", fix: Coordinate(latitude: 35.6785, longitude: 139.7660), locale: "ja_JP"),
        Shot(name: "iidabashi-ja", fix: Coordinate(latitude: 35.7000, longitude: 139.7440), locale: "ja_JP"),
        Shot(name: "yurakucho-at-the-station", fix: Coordinate(latitude: 35.6745, longitude: 139.7628)),
        Shot(name: "kyoto-dark", fix: Coordinate(latitude: 34.9822, longitude: 135.7580), isDark: true),
        Shot(
            name: "kyoto-large-text", fix: Coordinate(latitude: 34.9822, longitude: 135.7580), size: .accessibility2),
    ]

    @Test(arguments: shots) func draw(_ shot: Shot) async throws {
        try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        let library = try StationLibrary.bundled()
        let source = FakeLocationSource(.allowed)
        let location = LocationModel(source: source)
        let home = MapHomeView(map: StationMapModel.bundled(), store: library, location: location) { _ in }
            .safeAreaInset(edge: .top) {
                SearchBar {}.padding(.horizontal, Space.pt16).padding(.top, Space.pt8)
            }
            .environment(\.locale, Locale(identifier: shot.locale))
            .dynamicTypeSize(shot.size)
        let window = try Host.show(home)
        window.overrideUserInterfaceStyle = shot.isDark ? .dark : .light
        try await Host.settle()
        if let fix = shot.fix {
            source.onEvent?(.fix(UserFix(coordinate: fix, accuracyMeters: 10)))
        }
        try await Task.sleep(for: .seconds(7))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let image = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: Self.folder.appendingPathComponent("\(shot.name).png"))
        window.isHidden = true
    }
}
