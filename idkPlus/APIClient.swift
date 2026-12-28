import Foundation

enum APIError: Error, LocalizedError {
    case invalidURL, network(String), decoding(String)
    var errorDescription: String? {
        switch self {
        case .invalidURL: return L10n.shared.t("err.invalid_url")
        case .network(let m): return "\(L10n.shared.t("err.network")): \(m)"
        case .decoding(let m): return "\(L10n.shared.t("err.decoding")): \(m)"
        }
    }
}

final class APIClient {
    static let shared = APIClient()
    private let session = URLSession.shared

    func check(udid: String) async throws -> CheckResult {
        guard let url = URL(string: "\(Config.apiBase)/api/check?udid=\(udid)") else {
            throw APIError.invalidURL
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 15
        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw APIError.network("no response") }
        if http.statusCode == 503 { throw APIError.network(L10n.shared.t("err.maintenance")) }
        if http.statusCode >= 400 { throw APIError.network("HTTP \(http.statusCode)") }
        do { return try JSONDecoder().decode(CheckResult.self, from: data) }
        catch { throw APIError.decoding(error.localizedDescription) }
    }
}