import Foundation

struct PrivacyManifest: Decodable {
    struct AccessedAPI: Decodable {
        let category: String
        let reasons: [String]

        enum CodingKeys: String, CodingKey {
            case category = "NSPrivacyAccessedAPIType"
            case reasons = "NSPrivacyAccessedAPITypeReasons"
        }
    }

    struct CollectedData: Decodable {
        let type: String

        enum CodingKeys: String, CodingKey {
            case type = "NSPrivacyCollectedDataType"
        }
    }

    let tracks: Bool
    let trackingDomains: [String]
    let collectedData: [CollectedData]
    let accessedAPIs: [AccessedAPI]

    enum CodingKeys: String, CodingKey {
        case tracks = "NSPrivacyTracking"
        case trackingDomains = "NSPrivacyTrackingDomains"
        case collectedData = "NSPrivacyCollectedDataTypes"
        case accessedAPIs = "NSPrivacyAccessedAPITypes"
    }

    static func shipped(in app: Bundle = .main) throws -> PrivacyManifest {
        let url = app.bundleURL.appending(path: "PrivacyInfo.xcprivacy")
        return try PropertyListDecoder().decode(PrivacyManifest.self, from: Data(contentsOf: url))
    }
}

enum RequiredReasonAPI: String, CaseIterable {
    case fileTimestamp = "NSPrivacyAccessedAPICategoryFileTimestamp"
    case systemBootTime = "NSPrivacyAccessedAPICategorySystemBootTime"
    case diskSpace = "NSPrivacyAccessedAPICategoryDiskSpace"
    case activeKeyboards = "NSPrivacyAccessedAPICategoryActiveKeyboards"
    case userDefaults = "NSPrivacyAccessedAPICategoryUserDefaults"

    var reasonsForApps: Set<String> {
        switch self {
        case .fileTimestamp: ["DDA9.1", "C617.1", "3B52.1"]
        case .systemBootTime: ["35F9.1", "8FFB.1", "3D61.1"]
        case .diskSpace: ["85F4.1", "E174.1", "7D9E.1", "B728.1"]
        case .activeKeyboards: ["3EC4.1", "54BD.1"]
        case .userDefaults: ["CA92.1", "1C8F.1", "AC6B.1"]
        }
    }

    var symbols: [String] {
        switch self {
        case .fileTimestamp:
            [
                "_NSFileCreationDate", "_NSFileModificationDate", "_NSURLCreationDateKey",
                "_NSURLContentModificationDateKey", "fileModificationDate", "_stat", "_fstat", "_fstatat", "_lstat",
                "_getattrlist", "_getattrlistbulk", "_fgetattrlist", "_getattrlistat",
            ]
        case .systemBootTime:
            ["systemUptime", "_mach_absolute_time"]
        case .diskSpace:
            [
                "_NSURLVolumeAvailableCapacityKey", "_NSURLVolumeAvailableCapacityForImportantUsageKey",
                "_NSURLVolumeAvailableCapacityForOpportunisticUsageKey", "_NSURLVolumeTotalCapacityKey",
                "_NSFileSystemFreeSize", "_NSFileSystemSize", "_statfs", "_statvfs", "_fstatfs", "_fstatvfs",
            ]
        case .activeKeyboards:
            ["activeInputModes"]
        case .userDefaults:
            ["_OBJC_CLASS_$_NSUserDefaults"]
        }
    }

    func isUsed(in binary: Data) -> Bool {
        symbols.contains { binary.range(of: Data([0]) + Data($0.utf8) + Data([0])) != nil }
    }

    static func used(in binaries: [Data]) -> Set<RequiredReasonAPI> {
        Set(allCases.filter { api in binaries.contains(where: api.isUsed) })
    }
}

enum AppBinaries {
    static let machOMagic = Data([0xCF, 0xFA, 0xED, 0xFE])

    static func load(from app: Bundle = .main) throws -> [Data] {
        try FileManager.default.contentsOfDirectory(at: app.bundleURL, includingPropertiesForKeys: [.isRegularFileKey])
            .filter { try $0.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true }
            .map { try Data(contentsOf: $0, options: .alwaysMapped) }
            .filter { $0.starts(with: machOMagic) }
    }
}
