import Foundation

enum PhotoStoreError: Error, Equatable {
    case badResponse(Int)
}

actor PhotoStore {
    typealias Fetch = @Sendable (URL) async throws -> Data

    let directory: URL
    let policy: PhotoCachePolicy
    private let now: @Sendable () -> Date
    private let fetch: Fetch
    private(set) var entries: [String: PhotoCacheEntry]
    private var inFlight: [URL: Task<Data, Error>] = [:]

    init(
        directory: URL,
        policy: PhotoCachePolicy = .standard,
        now: @escaping @Sendable () -> Date = { Date() },
        fetch: @escaping Fetch
    ) {
        self.directory = directory
        self.policy = policy
        self.now = now
        self.fetch = fetch
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        entries = Self.readIndex(at: directory.appendingPathComponent(Self.indexName))
    }

    static let indexName = "index.json"

    func data(for url: URL) async throws -> Data {
        let name = PhotoCacheKey.fileName(for: url)
        if let entry = entries[name], entry.isFresh(at: now(), policy: policy),
            let data = try? Data(contentsOf: file(name))
        {
            entries[name]?.lastUsed = now()
            saveIndex()
            return data
        }
        return try await download(url, name: name)
    }

    func entry(for url: URL) -> PhotoCacheEntry? {
        entries[PhotoCacheKey.fileName(for: url)]
    }

    func purge() {
        let date = now()
        for (name, entry) in entries where entry.hasFile && !entry.isFresh(at: date, policy: policy) {
            dropFile(name)
        }
        entries = entries.filter { _, entry in
            entry.hasFile || date.timeIntervalSince(entry.lastUsed) < policy.forgetAfter
        }
        limitPermanentFiles()
        saveIndex()
    }

    private func download(_ url: URL, name: String) async throws -> Data {
        if let running = inFlight[url] {
            return try await running.value
        }
        let task = Task { [fetch] in try await fetch(url) }
        inFlight[url] = task
        defer { inFlight[url] = nil }
        let data = try await task.value
        store(data, name: name)
        return data
    }

    private func store(_ data: Data, name: String) {
        let date = now()
        var entry =
            entries[name] ?? PhotoCacheEntry(downloads: 0, savedAt: nil, lastUsed: date, bytes: 0, isPermanent: false)
        entry.downloads += 1
        entry.savedAt = date
        entry.lastUsed = date
        entry.bytes = data.count
        entry.isPermanent = entry.isPermanent || entry.downloads >= policy.downloadsToKeep
        guard (try? data.write(to: file(name), options: .atomic)) != nil else { return }
        entries[name] = entry
        limitPermanentFiles()
        saveIndex()
    }

    private func limitPermanentFiles() {
        var permanent = entries.filter { $0.value.isPermanent && $0.value.hasFile }
            .sorted { $0.value.lastUsed < $1.value.lastUsed }
        var total = permanent.map(\.value.bytes).reduce(0, +)
        while total > policy.permanentByteLimit, let oldest = permanent.first {
            permanent.removeFirst()
            total -= oldest.value.bytes
            entries[oldest.key]?.isPermanent = false
            entries[oldest.key]?.downloads = 0
            entries[oldest.key]?.savedAt = now()
        }
    }

    private func dropFile(_ name: String) {
        try? FileManager.default.removeItem(at: file(name))
        entries[name]?.savedAt = nil
        entries[name]?.bytes = 0
    }

    private func file(_ name: String) -> URL {
        directory.appendingPathComponent(name)
    }

    private func saveIndex() {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        try? data.write(to: directory.appendingPathComponent(Self.indexName), options: .atomic)
    }

    private static func readIndex(at url: URL) -> [String: PhotoCacheEntry] {
        guard let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: PhotoCacheEntry].self, from: data)) ?? [:]
    }
}
