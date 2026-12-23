import Foundation
import Testing

@testable import JRStationsMap

final class Clock: @unchecked Sendable {
    private let lock = NSLock()
    private var current = Date(timeIntervalSince1970: 1_800_000_000)

    var now: Date {
        lock.withLock { current }
    }

    func advance(days: Double) {
        lock.withLock { current = current.addingTimeInterval(days * PhotoCachePolicy.day) }
    }
}

final class Server: @unchecked Sendable {
    private let lock = NSLock()
    private var counts: [URL: Int] = [:]
    private var offline = false

    func goOffline() {
        lock.withLock { offline = true }
    }

    func goOnline() {
        lock.withLock { offline = false }
    }

    func downloads(of url: URL) -> Int {
        lock.withLock { counts[url] ?? 0 }
    }

    func fetch(_ url: URL) async throws -> Data {
        let (count, isOffline) = lock.withLock {
            counts[url, default: 0] += 1
            return (counts[url, default: 0], offline)
        }
        if isOffline {
            throw URLError(.notConnectedToInternet)
        }
        if url.lastPathComponent == "missing.jpg" {
            throw PhotoStoreError.badResponse(404)
        }
        return Data("\(url.lastPathComponent) #\(count)".utf8)
    }
}

struct PhotoStoreTests {
    static let photo = URL(filePath: "/commons/kyoto.jpg")
    static let other = URL(filePath: "/commons/toji.jpg")

    let clock = Clock()
    let server = Server()
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)

    func store(policy: PhotoCachePolicy = .standard) -> PhotoStore {
        let server = server
        let clock = clock
        return PhotoStore(
            directory: directory, policy: policy, now: { clock.now }, fetch: { try await server.fetch($0) })
    }

    @Test func aLoadedPhotoIsServedFromTheDeviceForThreeDays() async throws {
        let store = store()
        let first = try await store.data(for: Self.photo)
        clock.advance(days: 2.9)
        let again = try await store.data(for: Self.photo)
        #expect(first == again)
        #expect(server.downloads(of: Self.photo) == 1)
    }

    @Test func aTemporaryPhotoIsDownloadedAgainAfterThreeDays() async throws {
        let store = store()
        _ = try await store.data(for: Self.photo)
        clock.advance(days: 3.1)
        let again = try await store.data(for: Self.photo)
        #expect(again == Data("kyoto.jpg #2".utf8))
        #expect(server.downloads(of: Self.photo) == 2)
        #expect(await store.entry(for: Self.photo)?.isPermanent == false)
    }

    @Test func aPhotoDownloadedMoreThanTwiceIsKeptForGood() async throws {
        let store = store()
        for _ in 0..<3 {
            _ = try await store.data(for: Self.photo)
            clock.advance(days: 4)
        }
        let entry = try #require(await store.entry(for: Self.photo))
        #expect(entry.downloads == 3)
        #expect(entry.isPermanent)
        clock.advance(days: 365)
        await store.purge()
        _ = try await store.data(for: Self.photo)
        #expect(server.downloads(of: Self.photo) == 3)
    }

    @Test func purgeDeletesExpiredFilesButRemembersTheCount() async throws {
        let store = store()
        _ = try await store.data(for: Self.photo)
        clock.advance(days: 3.5)
        await store.purge()
        let entry = try #require(await store.entry(for: Self.photo))
        #expect(!entry.hasFile)
        #expect(entry.downloads == 1)
        let file = directory.appendingPathComponent(PhotoCacheKey.fileName(for: Self.photo))
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }

    @Test func purgeForgetsPhotosNotSeenForAMonth() async throws {
        let store = store()
        _ = try await store.data(for: Self.photo)
        clock.advance(days: 31)
        await store.purge()
        #expect(await store.entry(for: Self.photo) == nil)
    }

    @Test func theCacheSurvivesARestart() async throws {
        _ = try await store().data(for: Self.photo)
        let reopened = store()
        _ = try await reopened.data(for: Self.photo)
        #expect(server.downloads(of: Self.photo) == 1)
        #expect(await reopened.entry(for: Self.photo)?.downloads == 1)
    }

    @Test func permanentPhotosOverTheLimitGoBackToTemporary() async throws {
        let small = PhotoCachePolicy(
            lifetime: PhotoCachePolicy.day, downloadsToKeep: 1, permanentByteLimit: 20, forgetAfter: 30)
        let store = store(policy: small)
        _ = try await store.data(for: Self.photo)
        clock.advance(days: 0.1)
        _ = try await store.data(for: Self.other)
        #expect(await store.entry(for: Self.photo)?.isPermanent == false)
        #expect(await store.entry(for: Self.other)?.isPermanent == true)
    }

    @Test func offlineAnOutOfDatePhotoStillShowsFromTheDevice() async throws {
        let store = store()
        let first = try await store.data(for: Self.photo)
        clock.advance(days: 3.1)
        server.goOffline()
        let offline = try await store.data(for: Self.photo)
        #expect(offline == first)
        #expect(server.downloads(of: Self.photo) == 2)
        #expect(await store.entry(for: Self.photo)?.lastUsed == clock.now)
    }

    @Test func offlineAPhotoNeverSavedFailsWithTheNetworkError() async throws {
        let store = store()
        server.goOffline()
        await #expect(throws: URLError(.notConnectedToInternet)) {
            try await store.data(for: Self.photo)
        }
        #expect(await store.entry(for: Self.photo) == nil)
    }

    @Test func aFailedDownloadStoresNothing() async throws {
        let store = store()
        let missing = URL(filePath: "/commons/missing.jpg")
        await #expect(throws: PhotoStoreError.badResponse(404)) {
            try await store.data(for: missing)
        }
        #expect(await store.entry(for: missing) == nil)
    }

    @Test func twoViewsAskingAtOnceShareOneDownload() async throws {
        let server = server
        let clock = clock
        let slow: PhotoStore.Fetch = { url in
            try await Task.sleep(for: .milliseconds(200))
            return try await server.fetch(url)
        }
        let store = PhotoStore(directory: directory, now: { clock.now }, fetch: slow)
        async let first = store.data(for: Self.photo)
        async let second = store.data(for: Self.photo)
        let both = try await [first, second]
        #expect(both[0] == both[1])
        #expect(server.downloads(of: Self.photo) == 1)
    }

    @Test func aDamagedIndexStartsEmpty() async throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: directory.appendingPathComponent(PhotoStore.indexName))
        let store = store()
        #expect(await store.entries.isEmpty)
        _ = try await store.data(for: Self.photo)
        #expect(await store.entry(for: Self.photo)?.downloads == 1)
    }

    @Test func aCacheThatCannotWriteStillShowsThePhoto() async throws {
        try Data().write(to: directory)
        let store = store()
        let data = try await store.data(for: Self.photo)
        #expect(data == Data("kyoto.jpg #1".utf8))
        #expect(await store.entry(for: Self.photo) == nil)
    }

    @Test func fileNamesAreStableAndDistinct() {
        #expect(PhotoCacheKey.fileName(for: Self.photo) == PhotoCacheKey.fileName(for: Self.photo))
        #expect(PhotoCacheKey.fileName(for: Self.photo) != PhotoCacheKey.fileName(for: Self.other))
        #expect(PhotoCacheKey.fileName(for: Self.photo).hasSuffix(".img"))
    }
}
