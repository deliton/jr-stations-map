import SwiftUI
import Testing
import UIKit

@testable import JRStationsMap

@MainActor
@Suite(.serialized)
struct PhotoRetryTests {
    let server = Server()
    let photo = PlacePhotoSample.photos([DrawnPhoto.landscape])[0]

    func store() -> PhotoStore {
        let server = server
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        return PhotoStore(directory: directory) { url in
            _ = try await server.fetch(url)
            return try await DrawnPhoto.fetch(url)
        }
    }

    @Test func theConnectionComingBackAsksForAnotherTry() {
        let retry = PhotoRetry()
        retry.connectionChanged(isOnline: true)
        #expect(retry.round == 0)
        retry.connectionChanged(isOnline: false)
        retry.connectionChanged(isOnline: false)
        #expect(retry.round == 0)
        retry.connectionChanged(isOnline: true)
        retry.connectionChanged(isOnline: true)
        #expect(retry.round == 1)
        retry.again()
        #expect(retry.round == 2)
    }

    @Test func watchingTheConnectionDoesNotAskForATryByItself() async throws {
        let retry = PhotoRetry()
        retry.watch()
        retry.watch()
        try await Host.settle()
        #expect(retry.round == 0)
    }

    @Test func comingBackToTheAppTriesTheMissingPhotosAgain() {
        let model = AppModel(
            options: LaunchOptions(arguments: ["-skipSplash"]),
            settings: AppSettings(defaults: Fresh.defaults()),
            photos: Fresh.photos(),
            open: { FailingStore() }
        )
        let root = RootView(model: model)
        root.sceneChanged(to: .background)
        #expect(model.photoRetry.round == 0)
        root.sceneChanged(to: .active)
        #expect(model.photoRetry.round == 1)
    }

    @Test func aPhotoThatFailedIsLoadedOnTheNextTry() async {
        let loader = PhotoLoader()
        let store = store()
        await loader.load(nil, from: store)
        await loader.load(photo.url, from: nil)
        #expect(loader.image == nil && !loader.hasFailed)
        server.goOffline()
        await loader.load(photo.url, from: store)
        #expect(loader.image == nil && loader.hasFailed)
        server.goOnline()
        await loader.load(photo.url, from: store)
        #expect(loader.image != nil && !loader.hasFailed)
        #expect(server.downloads(of: photo.url) == 2)
    }

    @Test func aPhotoOnScreenIsNotReadAgain() async {
        let loader = PhotoLoader()
        let store = store()
        await loader.load(photo.url, from: store)
        let first = loader.image
        await loader.load(photo.url, from: store)
        #expect(first != nil && loader.image === first)
    }

    @Test func aPhotoOnScreenArrivesWhenTheConnectionComesBack() async throws {
        let retry = PhotoRetry()
        let store = store()
        server.goOffline()
        let window = try Host.show(
            CachedPhoto(photo: photo, fallback: EmptyPhoto(icon: .train, size: Size.hub))
                .frame(width: 100, height: 100)
                .environment(\.photoStore, store)
                .environment(retry)
        )
        try await Host.settle()
        #expect(server.downloads(of: photo.url) == 1)
        #expect(await store.entry(for: photo.url) == nil)
        retry.connectionChanged(isOnline: false)
        server.goOnline()
        retry.connectionChanged(isOnline: true)
        try await Host.settle()
        #expect(server.downloads(of: photo.url) == 2)
        #expect(await store.entry(for: photo.url)?.downloads == 1)
        window.isHidden = true
    }
}
