import Foundation

enum RemoteSignError: Error, LocalizedError {
    case badResponse, missingIPA, failed(String)
    var errorDescription: String? {
        switch self {
        case .badResponse: return "استجابة غير صالحة من خادم التوقيع"
        case .missingIPA: return "رابط IPA مفقود"
        case .failed(let m): return m
        }
    }
}

final class RemoteSigner {
    static let shared = RemoteSigner()
    private let base = Config.signerBase
    private let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 60
        cfg.timeoutIntervalForResource = 600
        return URLSession(configuration: cfg)
    }()

    // MARK: - Public API

    /// يرفع IPA + P12 + provision + password إلى خادم zsign البايثوني
    /// ويرجع رابط الـ IPA الموقّع (http://...)
    func sign(
        ipaData: Data,
        ipaName: String,
        p12Data: Data,
        provisionData: Data,
        password: String,
        bundleId: String,
        appName: String,
        progress: ((String) -> Void)? = nil
    ) async throws -> String {

        progress?("رفع الملفات إلى خادم التوقيع...")
        let boundary = "----idkstore-\(UUID().uuidString)"
        var body = Data()

        func addField(_ name: String, _ value: String) {
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n".data(using: .utf8)!)
            body.append("\(value)\r\n".data(using: .utf8)!)
        }
        func addFile(_ name: String, _ filename: String, _ data: Data, _ mime: String) {
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"\(name)\"; filename=\"\(filename)\"\r\n".data(using: .utf8)!)
            body.append("Content-Type: \(mime)\r\n\r\n".data(using: .utf8)!)
            body.append(data)
            body.append("\r\n".data(using: .utf8)!)
        }

        addField("password", password)
        addField("bundleId", bundleId)
        addField("appName", appName)
        addFile("ipa", "app.ipa", ipaData, "application/octet-stream")
        addFile("p12", "cert.p12", p12Data, "application/x-pkcs12")
        addFile("provision", "app.mobileprovision", provisionData, "application/octet-stream")
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)

        guard let url = URL(string: "\(base)/sign") else { throw RemoteSignError.badResponse }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        let (respData, resp) = try await session.upload(for: req, from: body)
        guard let http = resp as? HTTPURLResponse, http.statusCode < 400 else {
            let text = String(data: respData, encoding: .utf8) ?? ""
            throw RemoteSignError.failed(text.isEmpty ? "HTTP error" : text)
        }

        let json = try? JSONSerialization.jsonObject(with: respData) as? [String: Any]
        if let j = json {
            if let direct = j["ipaUrl"] as? String ?? j["ipa_url"] as? String
                ?? j["downloadUrl"] as? String ?? j["download_url"] as? String
                ?? j["url"] as? String ?? j["output"] as? String {
                return try absolutize(direct)
            }
            if let jobId = j["jobId"] as? String ?? j["job_id"] as? String ?? j["id"] as? String {
                progress?("جاري التوقيع...")
                return try await pollJob(jobId, progress: progress)
            }
        }
        let raw = String(data: respData, encoding: .utf8) ?? ""
        throw RemoteSignError.failed(raw)
    }

    private func pollJob(_ jobId: String, progress: ((String) -> Void)?) async throws -> String {
        for _ in 0..<240 {
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            let urlStr = "\(base)/jobs/\(jobId)"
            var req = URLRequest(url: URL(string: urlStr)!)
            req.timeoutInterval = 15
            var data: Data?
            var statusCode = 404
            if let (d, resp) = try? await session.data(for: req) {
                data = d
                statusCode = (resp as? HTTPURLResponse)?.statusCode ?? 404
            }
            if statusCode == 404 {
                // جرّب /status/
                if let (d, resp) = try? await session.data(for: URLRequest(url: URL(string: "\(base)/status/\(jobId)")!)) {
                    data = d
                    statusCode = (resp as? HTTPURLResponse)?.statusCode ?? 404
                }
            }
            guard statusCode < 400, let d = data,
                  let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else {
                continue
            }
            let rawStatus = (j["status"] as? String ?? j["state"] as? String ?? "").lowercased()
            let url = j["ipaUrl"] as? String ?? j["ipa_url"] as? String
                ?? j["downloadUrl"] as? String ?? j["download_url"] as? String
                ?? j["url"] as? String ?? j["output"] as? String

            if ["done","completed","success","finished","ok"].contains(rawStatus), let u = url {
                return try absolutize(u)
            }
            if ["failed","error","cancelled"].contains(rawStatus) {
                let msg = (j["log"] as? String) ?? (j["error"] as? String) ?? "فشل التوقيع"
                throw RemoteSignError.failed(msg)
            }
        }
        throw RemoteSignError.failed("انتهت مدة الانتظار")
    }

    private func absolutize(_ urlStr: String) throws -> String {
        if urlStr.hasPrefix("http://") || urlStr.hasPrefix("https://") { return urlStr }
        if urlStr.hasPrefix("/") { return base + urlStr }
        return base + "/" + urlStr
    }

    // MARK: - Download app IPA from store source
    func downloadIPA(from urlString: String) async throws -> Data {
        guard let url = URL(string: urlString) else { throw RemoteSignError.missingIPA }
        let (data, _) = try await session.data(from: url)
        return data
    }
}