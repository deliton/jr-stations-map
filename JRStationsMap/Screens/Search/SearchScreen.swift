import SwiftUI

struct SearchScreen: View {
    let recents: RecentSearchStore
    let isAnimated: Bool
    @State private var model: SearchModel
    @Environment(Router.self) private var router
    @Environment(\.stationStore) private var store
    @Environment(LocationModel.self) private var location: LocationModel?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(recents: RecentSearchStore, model: SearchModel = SearchModel(), isAnimated: Bool = true) {
        self.recents = recents
        self.isAnimated = isAnimated
        _model = State(initialValue: model)
    }

    var body: some View {
        VStack(spacing: 0) {
            SearchHeader(text: $model.text, isEditing: $model.isEditing, onBack: router.closeSearch)
            ScrollView {
                content
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .animation(Motion.respecting(reduceMotion, Motion.fade), value: model.state)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color(.surface))
        .task(id: model.trigger) { await model.run(in: store) }
        .onAppear(perform: focus)
    }

    private func focus() {
        guard isAnimated else { return }
        model.isEditing = true
    }

    @ViewBuilder private var content: some View {
        switch model.state {
        case .idle:
            if !recents.items.isEmpty {
                RecentSearches(items: recents.items, onSelect: model.pick)
                    .accessibilityIdentifier("search.recent")
            }
        case .searching(let query):
            SearchLoadingState(query: query, isAnimated: isAnimated)
        case .results(let results) where results.isEmpty:
            SearchEmptyState(query: results.query)
                .accessibilityIdentifier("search.empty")
        case .results(let results):
            SearchResultsList(
                query: results.query,
                groups: SearchGroup.groups(for: results, from: location?.fix),
                onSelect: SearchOpener(model: model, recents: recents, router: router).open
            )
            .accessibilityIdentifier("search.results")
            if !SearchMeta.credits(for: results).isEmpty {
                ScreenCreditsFooter(credits: SearchMeta.credits(for: results))
                    .padding(.horizontal, Space.pt16)
                    .padding(.bottom, Space.pt24)
            }
        case .failed:
            StatusMessage.failed(retry: model.retry)
        }
    }
}

#Preview("Search · Recent") {
    SearchScreen(recents: RecentSearchStore(defaults: PreviewData.recentDefaults()), isAnimated: false)
        .environment(Router())
        .environment(\.stationStore, PreviewData.library)
}
