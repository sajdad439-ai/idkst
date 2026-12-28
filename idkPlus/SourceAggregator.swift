import Foundation

final class SourceAggregator {
    static let shared = SourceAggregator()
    private let cacheFile: URL = {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("apps_cache.json")
    }()
    private let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 20
        cfg.timeoutIntervalForResource = 40
        return URLSession(configuration: cfg)
    }()

    func loadCached() -> [StoreApp] {
        guard let data = try? Data(contentsOf: cacheFile) else { return [] }
        return (try? JSONDecoder().decode([StoreApp].self, from: data)) ?? []
    }
    func saveCache(_ apps: [StoreApp]) {
        if let data = try? JSONEncoder().encode(apps) { try? data.write(to: cacheFile) }
    }

    func fetchAll() async -> [StoreApp] {
        await withTaskGroup(of: [AltStoreApp].self) { group in
            for urlString in Config.sources {
                group.addTask { await self.fetchOne(urlString) }
            }
            var all: [AltStoreApp] = []
            for await apps in group { all.append(contentsOf: apps) }
            return self.mergeAndEnrich(all)
        }
    }

    private func fetchOne(_ urlString: String) async -> [AltStoreApp] {
        guard let url = URL(string: urlString) else { return [] }
        var req = URLRequest(url: url)
        req.setValue("idk-store/1.0", forHTTPHeaderField: "User-Agent")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        do {
            let (data, resp) = try await session.data(for: req)
            guard let http = resp as? HTTPURLResponse, http.statusCode < 400 else { return [] }
            let src = try JSONDecoder().decode(AltStoreSource.self, from: data)
            return src.apps ?? []
        } catch { return [] }
    }

    private func mergeAndEnrich(_ apps: [AltStoreApp]) -> [StoreApp] {
        var byId: [String: AltStoreApp] = [:]
        for app in apps {
            let id = app.bundleIdentifier ?? app.name ?? UUID().uuidString
            let existing = byId[id]
            let curLen = (app.localizedDescription ?? "").count
            let oldLen = (existing?.localizedDescription ?? "").count
            if existing == nil || curLen > oldLen { byId[id] = app }
        }
        return byId.values.compactMap { a -> StoreApp? in
            guard let id = a.bundleIdentifier, !id.isEmpty else { return nil }
            let name = (a.name?.trimmingCharacters(in: .whitespaces).isEmpty == false)
                ? a.name! : (id.components(separatedBy: ".").last ?? id)
            var shots = a.screenshots ?? []
            if shots.isEmpty { shots = [Config.defaultBanner] }
            shots.insert(Config.devBadge, at: 0)
            let subBase = (a.subtitle ?? "").trimmingCharacters(in: .whitespaces)
            let subtitle = subBase.isEmpty ? "تم الرفع بواسطة dev idk" : "تم الرفع بواسطة dev idk • \(subBase)"
            return StoreApp(
                id: id,
                name: name,
                developer: a.developerName ?? Config.developerName,
                subtitle: subtitle,
                description: a.localizedDescription ?? a.subtitle ?? "",
                iconURL: a.iconURL ?? Config.devBadge,
                screenshots: shots,
                category: a.category ?? "other",
                versions: a.versions ?? [],
                tint: a.tintColor ?? "#ff375f"
            )
        }
        .sorted { $0.name.lowercased() < $1.name.lowercased() }
    }
}