import Foundation

struct CheckResult: Codable {
    let subscribed: Bool
    let status: String
    let name: String?
    let signState: String?
    let signError: String?
    let ready: Bool?
    let installReady: Bool?
    let downloadUrl: String?
}

struct AltStoreSource: Codable {
    let apps: [AltStoreApp]?
}

struct AltStoreApp: Codable, Hashable {
    let name: String?
    let bundleIdentifier: String?
    let developerName: String?
    let subtitle: String?
    let localizedDescription: String?
    let iconURL: String?
    let tintColor: String?
    let category: String?
    let screenshots: [String]?
    let versions: [AltStoreVersion]?
}

struct AltStoreVersion: Codable, Hashable {
    let version: String?
    let date: String?
    let size: Int?
    let downloadURL: String?
    let minOSVersion: String?
}

struct StoreApp: Identifiable, Hashable {
    let id: String
    let name: String
    let developer: String
    let subtitle: String
    let description: String
    let iconURL: String
    let screenshots: [String]
    let category: String
    let versions: [AltStoreVersion]
    let tint: String

    var latestVersion: AltStoreVersion? { versions.first }
}

struct Certificate: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var name: String
    var p12Data: Data
    var provisionData: Data?
    var password: String
    var teamID: String?
    var bundleID: String?
    var expiresAt: Date?
    var importedAt: Date = Date()
    var provisionUUID: String?
    var platform: String?

    var isExpired: Bool {
        guard let e = expiresAt else { return false }
        return e < Date()
    }
    var daysRemaining: Int? {
        guard let e = expiresAt else { return nil }
        return Calendar.current.dateComponents([.day], from: Date(), to: e).day
    }
}

struct ProvisionInfo {
    var name: String?
    var teamID: String?
    var bundleID: String?
    var expiresAt: Date?
    var uuid: String?
    var platform: String?
}