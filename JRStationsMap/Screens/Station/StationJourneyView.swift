import SwiftUI

struct StationJourneyView: View {
    let isAnimated: Bool
    @State private var journey: StationJourney

    init(journey: StationJourney, isAnimated: Bool) {
        self.isAnimated = isAnimated
        _journey = State(initialValue: journey)
    }

    var body: some View {
        ZStack {
            ForEach(journey.pages) { page in
                StationJourneyPage(page: page, journey: journey, isAnimated: isAnimated)
                    .scrollDisabled(journey.isChangingPage && journey.isFront(page))
                    .accessibilityHidden(!journey.isFront(page))
                    .environment(\.isFrontPage, journey.isFront(page))
                    .zIndex(-Double(page.id))
                    .transition(.asymmetric(insertion: .identity, removal: .opacity))
            }
        }
    }
}

struct StationJourneyPage: View {
    let page: StationPage
    let journey: StationJourney
    let isAnimated: Bool

    var body: some View {
        StationOverview(
            content: page.content,
            isAnimated: isAnimated && page.arrival == nil,
            walk: StationWalk(journey: journey, page: page)
        )
        .task { await arrive() }
    }

    private func arrive() async {
        guard let arrival = page.arrival else { return }
        let pause = Task { try? await Task.sleep(for: Motion.arrivalPause) }
        await page.pin.align(arrival.lineID, to: arrival.top)
        _ = await pause.value
        withAnimation(Motion.dissolve) {
            journey.show(page)
        }
    }
}
