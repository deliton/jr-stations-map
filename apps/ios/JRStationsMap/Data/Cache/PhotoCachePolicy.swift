import Foundation

struct PhotoCachePolicy: Sendable {
    static let day: TimeInterval = 24 * 60 * 60
    static let standard = PhotoCachePolicy(
        lifetime: 3 * day,
        downloadsToKeep: 3,
        permanentByteLimit: 200 * 1024 * 1024,
        forgetAfter: 30 * day
    )

    let lifetime: TimeInterval
    let downloadsToKeep: Int
    let permanentByteLimit: Int
    let forgetAfter: TimeInterval
}

struct PhotoCacheEntry: Codable, Hashable, Sendable {
    var downloads: Int
    var savedAt: Date?
    var lastUsed: Date
    var bytes: Int
    var isPermanent: Bool

    var hasFile: Bool {
        savedAt != nil
    }

    func isFresh(at now: Date, policy: PhotoCachePolicy) -> Bool {
        guard let savedAt else { return false }
        return isPermanent || now.timeIntervalSince(savedAt) < policy.lifetime
    }
}

enum PhotoCacheKey {
    static func fileName(for url: URL) -> String {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in url.absoluteString.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x0000_0100_0000_01b3
        }
        return String(hash, radix: 16) + ".img"
    }
}
