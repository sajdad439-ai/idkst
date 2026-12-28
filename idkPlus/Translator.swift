import Foundation

final class Translator {
    static let shared = Translator()
    private var cache: [String: String] = [:]
    private let cacheFile: URL = {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("translations.json")
    }()
    private init() { load() }

    private func load() {
        if let data = try? Data(contentsOf: cacheFile),
           let dict = try? JSONDecoder().decode([String: String].self, from: data) { cache = dict }
    }
    private func save() {
        if let data = try? JSONEncoder().encode(cache) { try? data.write(to: cacheFile) }
    }
    private func key(_ text: String, _ lang: String) -> String {
        "\(lang)|\(text.prefix(60))|\(text.count)"
    }

    func translate(_ text: String, to lang: String) async -> String {
        if text.trimmingCharacters(in: .whitespaces).isEmpty { return text }
        if lang == "en" { return text }
        let k = key(text, lang)
        if let c = cache[k] { return c }
        let tl = (lang == "zh-Hans") ? "zh-CN" : lang
        guard let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=\(tl)&dt=t&q=\(encoded)")
        else { return text }
        do {
            var req = URLRequest(url: url); req.timeoutInterval = 8
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else { return text }
            if let json = try JSONSerialization.jsonObject(with: data) as? [Any],
               let arr = json.first as? [Any] {
                var out = ""
                for item in arr {
                    if let part = item as? [Any], let s = part.first as? String { out += s }
                }
                let cleaned = out.trimmingCharacters(in: .whitespacesAndNewlines)
                if !cleaned.isEmpty {
                    cache[k] = cleaned
                    save()
                    return cleaned
                }
            }
        } catch {}
        return text
    }
}