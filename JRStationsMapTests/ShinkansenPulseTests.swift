import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct ShinkansenPulseTests {
    @Test func theRingsPulseOnAWindowAndRestWithReduceMotion() throws {
        let window = try Host.show(Color.clear)
        let view = ShinkansenPulseView(frame: CGRect(x: 0, y: 0, width: 60, height: 60))
        view.show(isMoving: true, isDark: true)
        #expect(view.rings.allSatisfy { $0.animation(forKey: ShinkansenPulseView.key) == nil })
        window.addSubview(view)
        view.layoutIfNeeded()
        #expect(view.rings.allSatisfy { $0.animation(forKey: ShinkansenPulseView.key) != nil })
        view.show(isMoving: false, isDark: false)
        #expect(view.rings.allSatisfy { $0.animation(forKey: ShinkansenPulseView.key) == nil })
        #expect(view.rings.map(\.opacity) == [0.55, 0.3])
        #expect(view.rings.map { ($0.transform.m11 * 100).rounded() } == [135, 170])
        window.isHidden = true
    }

    @Test func aPulsingRingGrowsAndFadesOnTheScreen() async throws {
        let window = try Host.show(Color.clear)
        let view = ShinkansenPulseView(frame: CGRect(x: 100, y: 100, width: 60, height: 60))
        view.show(isMoving: true, isDark: true)
        window.addSubview(view)
        view.layoutIfNeeded()
        try await Host.settle()
        let ring = try #require(view.rings.first)
        let shown = try #require(ring.presentation())
        #expect(shown.opacity != ring.opacity)
        #expect(shown.transform.m11 != ring.transform.m11)
        window.isHidden = true
    }

    @Test func everyStopPulsesEvenWhereItsTagDoesNotFit() async throws {
        var stop = StationRecord(id: "a", title: "A", latitude: 35, longitude: 135)
        let local = StationRecord(id: "b", title: "B", latitude: 35, longitude: 135)
        stop.isShinkansenStop = true
        let window = try Host.show(
            VStack {
                StationMapMarker(station: stop, hub: nil) { _ in }
                StationMapMarker(station: stop, hub: nil, tag: .right) { _ in }
                StationMapMarker(station: local, hub: nil) { _ in }
            }
        )
        try await Host.settle()
        #expect(ShinkansenViewTests.views(ShinkansenPulseView.self, in: window).count == 2)
        window.isHidden = true
    }
}
