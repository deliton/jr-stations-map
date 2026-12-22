import Foundation
import Testing

struct PrivacyManifestTests {
    @Test func theBuiltAppCarriesAManifestWithNoTrackingAndNoCollectedData() throws {
        let manifest = try PrivacyManifest.shipped()
        #expect(!manifest.tracks)
        #expect(manifest.trackingDomains.isEmpty)
        #expect(manifest.collectedData.map(\.type).isEmpty)
    }

    @Test func theManifestDeclaresExactlyTheRequiredReasonAPIsInTheBuiltApp() throws {
        let binaries = try AppBinaries.load()
        let used = RequiredReasonAPI.used(in: binaries).map(\.rawValue)
        let declared = try PrivacyManifest.shipped().accessedAPIs.map(\.category)
        #expect(!binaries.isEmpty)
        #expect(declared.sorted() == used.sorted())
    }

    @Test func everyDeclaredReasonIsOneAppleAcceptsForItsCategory() throws {
        for api in try PrivacyManifest.shipped().accessedAPIs {
            let category = try #require(RequiredReasonAPI(rawValue: api.category), "\(api.category)")
            #expect(!api.reasons.isEmpty, "\(api.category)")
            #expect(category.reasonsForApps.isSuperset(of: api.reasons), "\(api.category): \(api.reasons)")
        }
    }

    @Test(arguments: RequiredReasonAPI.allCases)
    func everyListedSymbolIsFoundInABinary(api: RequiredReasonAPI) {
        for symbol in api.symbols {
            let binary = Data("_first\0\(symbol)\0_last\0".utf8)
            #expect(RequiredReasonAPI.used(in: [Data(), binary]) == [api], "\(symbol)")
        }
    }

    @Test func aSymbolThatOnlyContainsAListedNameIsNotAUse() {
        let binary = Data("\0_sqlite3_stat\0_statement\0systemUptimeLabel\0".utf8)
        #expect(RequiredReasonAPI.used(in: [binary]).isEmpty)
    }
}
