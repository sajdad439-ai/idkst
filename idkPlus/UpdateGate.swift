import Foundation

final class UpdateGate {
    static let shared = UpdateGate()
    private(set) var updateRequired = false
    private(set) var message = ""

    func check() async {
        var req = URLRequest(url: Config.updateGateURL)
        req.timeoutInterval = 10
        req.cachePolicy = .reloadIgnoringLocalCacheData
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let text = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let up = text.uppercased()
            let isYes = up == "YES" || up.contains("\"YES\"")
            updateRequired = !isYes
            message = updateRequired ? text : ""
        } catch {
            updateRequired = false
        }
    }
}