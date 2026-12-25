import SwiftUI
import Testing
import UIKit

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct HostedComponentTests {
    @Test func shimmerStartsItsSweepOnAppear() async throws {
        let phase = Box<CGFloat?>(nil)
        let window = try Host.show(LoopProbe(phase: phase).shimmering())
        try await Host.settle()
        #expect(phase.value == 1)
        window.isHidden = true
    }

    @Test func staticShimmerHasNoSweep() async throws {
        let phase = Box<CGFloat?>(0)
        let window = try Host.show(LoopProbe(phase: phase).shimmering(false))
        try await Host.settle()
        #expect(phase.value == nil)
        window.isHidden = true
    }

    @Test func pulsesAndSpinnersStartLoopingOnAppear() async throws {
        let pulse = Box<CGFloat?>(nil)
        let spin = Box<CGFloat?>(nil)
        let window = try Host.show(
            VStack {
                LoopProbe(phase: pulse).pulsing(true)
                LoopProbe(phase: spin).spinning(true)
                UserLocationMarker()
                NowMarker(isAnimated: true)
                SearchLoadingState(query: "Kyo", isAnimated: true)
            }
        )
        try await Host.settle()
        #expect(pulse.value == 1)
        #expect(spin.value == 1)
        window.isHidden = true
    }

    @Test func theLoopAnimatesOnlyWhatItWraps() async throws {
        let inside = Box(false)
        let outside = Box(false)
        let window = try Host.show(
            PulseHalo(color: .accent, fromScale: 0.5, toScale: 2, fromOpacity: 0.5)
                .frame(width: 20, height: 20)
                .transaction { inside.value = inside.value || $0.animation != nil }
                .pulsing(true)
                .transaction { outside.value = outside.value || $0.animation != nil }
        )
        try await Host.settle()
        #expect(inside.value)
        #expect(!outside.value)
        window.isHidden = true
    }

    @Test func searchFieldKeepsFocusAndEditingInStep() async throws {
        let model = SearchModel()
        let window = try Host.show(SearchHarness(model: model))
        try await Host.settle()
        let field = try #require(Host.textFields(in: window).first)

        field.becomeFirstResponder()
        try await Host.settle()
        #expect(model.isEditing)

        model.isEditing = false
        try await Host.settle()
        #expect(!field.isFirstResponder)
        window.isHidden = true
    }
}

private struct LoopProbe: View {
    let phase: Box<CGFloat?>
    @Environment(\.loopProgress) private var current

    var body: some View {
        phase.value = current
        return Color.clear.frame(width: 10, height: 10)
    }
}

@Observable
private final class SearchModel {
    var text = "Kyo"
    var isEditing = false
}

private struct SearchHarness: View {
    @Bindable var model: SearchModel

    var body: some View {
        SearchField(text: $model.text, isEditing: $model.isEditing)
    }
}
