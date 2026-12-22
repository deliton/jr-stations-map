import SwiftUI
import Testing
import UIKit

@testable import JRStationsMap

struct HeaderReview: Sendable {
    let name: String
    let id: String
    let section: String
    var language = "en"
    var dark = false
    var large = false
    var height: CGFloat = 852
    var texts = false
}

@MainActor
@Suite(.serialized)
struct HeaderReviewTests {
    nonisolated static let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .appendingPathComponent("__Snapshots__/HeaderReview")

    nonisolated static let sections = ["overview", "history", "explore"]
    nonisolated static let stations = [("kyoto", "Q801046"), ("higashi-komoro", "Q11526660"), ("ajina", "Q873664")]

    nonisolated static var shots: [HeaderReview] {
        let basic = stations.flatMap { name, id in
            sections.map { HeaderReview(name: "\(name)-\($0)", id: id, section: $0) }
        }
        let long = stations.map { name, id in
            HeaderReview(name: "\(name)-history-long", id: id, section: "history", height: 5_200)
        }
        let variants = sections.dropFirst().flatMap { section in
            [
                HeaderReview(
                    name: "kyoto-\(section)-ja-dark", id: "Q801046", section: section, language: "ja", dark: true
                ),
                HeaderReview(name: "kyoto-\(section)-large", id: "Q801046", section: section, large: true),
            ]
        }
        let texts = stations.prefix(2).map { name, id in
            HeaderReview(name: "\(name)-history-with-texts", id: id, section: "history", texts: true)
        }
        let walks = [("tokyo", "Q283196"), ("sugamo", "Q801500"), ("toba", "Q7811445"), ("suidobashi", "Q801496")]
            .map { HeaderReview(name: "\($0.0)-explore", id: $0.1, section: "explore") }
        return basic + long + variants + texts + walks
    }

    nonisolated static let stories: [String: StationStory?] = [
        "Q801046": StationStory(
            title: nil,
            intro: LocalizedText(
                japanese: "京都駅は1877年2月5日に開業した。",
                english: "Kyōto Station opened on February 5, 1877. Shimogyō-ku is the area where the southern edge "
                    + "of the old imperial capital became a lower town in the medieval period."
            ),
            today: LocalizedText(
                japanese: "駅ビルは1997年に完成した4代目駅舎である。",
                english: "The current station building on the Karasuma side was completed in 1997."
            )
        ),
        "Q11526660": StationStory(
            title: LocalizedText(japanese: "国鉄の駅として開業", english: "Opened as a JNR Station"),
            intro: LocalizedText(
                japanese: "東小諸駅は、長野県小諸市甲にある駅である。",
                english: "Higashi-Komoro Station is a station in Komoro, Nagano Prefecture. "
                    + "It opened as a JNR station in 1952."
            ),
            today: LocalizedText(
                japanese: "東小諸駅は、小海線の駅である。",
                english: "Higashi-Komoro Station is a station on the Koumi Line."
            )
        ),
    ]

    @Test(arguments: shots) func draw(_ shot: HeaderReview) async throws {
        try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        let library = try StationLibrary.bundled()
        let loaded = try #require(try await StationContent.load(id: shot.id, from: library))
        var history = loaded.history
        if shot.texts { history.story = Self.stories[shot.id].flatMap { $0 } }
        let content = StationContent(
            detail: loaded.detail, lines: loaded.lines, fact: loaded.fact, history: history, places: loaded.places,
            tracks: loaded.tracks
        )
        let view = NavigationStack {
            StationOverview(content: content, isAnimated: false, section: shot.section).screenChrome()
        }
        .environment(Router())
        .environment(\.stationStore, library)
        .environment(\.photoStore, PhotoDownload.liveStore())
        .environment(\.locale, Locale(identifier: shot.language))
        .dynamicTypeSize(shot.large ? .accessibility2 : .large)
        let window = try Host.show(view)
        window.overrideUserInterfaceStyle = shot.dark ? .dark : .light
        window.frame = CGRect(x: 0, y: 0, width: 393, height: shot.height)
        window.layoutIfNeeded()
        try await Task.sleep(for: .seconds(shot.section == "history" ? 1 : 6))
        let format = UIGraphicsImageRendererFormat()
        format.scale = shot.height > 900 ? 1 : 2
        let image = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        let style = window.windowScene?.statusBarManager?.statusBarStyle.rawValue ?? -1
        let controller = window.rootViewController
        let note =
            "PROBE \(shot.name) bar \(style) controller "
            + "\(controller?.childForStatusBarStyle?.preferredStatusBarStyle.rawValue ?? -1) "
            + "\(controller?.preferredStatusBarStyle.rawValue ?? -1) inset \(window.safeAreaInsets.top)\n"
        try image.pngData()?.write(to: Self.folder.appendingPathComponent("\(shot.name).png"))
        let file = Self.folder.appendingPathComponent("\(shot.name).txt")
        try note.write(to: file, atomically: true, encoding: .utf8)
        window.isHidden = true
    }
}
