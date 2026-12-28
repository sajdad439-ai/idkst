import Foundation
import Security

enum CertificateParser {
    static func parseProvision(_ data: Data) -> ProvisionInfo? {
        guard let text = String(data: data, encoding: .isoLatin1) ?? String(data: data, encoding: .utf8),
              let s = text.range(of: "<?xml"),
              let e = text.range(of: "</plist>") else { return nil }
        let xml = String(text[s.lowerBound..<e.upperBound])
        guard let xmlData = xml.data(using: .utf8),
              let plist = try? PropertyListSerialization.propertyList(from: xmlData, options: [], format: nil) as? [String: Any]
        else { return nil }

        var info = ProvisionInfo()
        info.name = plist["Name"] as? String
        if let team = plist["TeamIdentifier"] as? [String] { info.teamID = team.first }
        info.uuid = plist["UUID"] as? String
        info.platform = (plist["Platform"] as? [String])?.first
        info.expiresAt = plist["ExpirationDate"] as? Date
        if let ent = plist["Entitlements"] as? [String: Any] {
            if let bid = ent["application-identifier"] as? String, let dot = bid.firstIndex(of: ".") {
                info.bundleID = String(bid[bid.index(after: dot)...])
            } else {
                info.bundleID = ent["application-identifier"] as? String
            }
        }
        return info
    }

    static func validateP12(_ data: Data, password: String) -> Bool {
        let delKey: [String: Any] = [kSecClass as String: kSecClassKey]
        let delCert: [String: Any] = [kSecClass as String: kSecClassCertificate]
        SecItemDelete(delKey as CFDictionary)
        SecItemDelete(delCert as CFDictionary)

        var items: CFArray?
        let opts: [String: Any] = [kSecImportExportPassphrase as String: password]
        let status = SecPKCS12Import(data as CFData, opts as CFDictionary, &items)

        SecItemDelete(delKey as CFDictionary)
        SecItemDelete(delCert as CFDictionary)

        return status == errSecSuccess
    }
}