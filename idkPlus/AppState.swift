import Foundation
import Combine

extension Notification.Name {
    static let udidReceived = Notification.Name("udidReceived")
}

@MainActor
final class AppState: ObservableObject {
    @Published var udid: String = ""
    @Published var checkResult: CheckResult?
    @Published var isLoading = false
    @Published var error: String?
    @Published var apps: [StoreApp] = []
    @Published var isLoadingApps = false
    @Published var appsError: String?
    @Published var updateRequired = false
    @Published var updateMessage = ""

    private var pollTask: Task<Void, Never>?
    private var checkInFlight = false
    private var cancellables = Set<AnyCancellable>()

    init() {
        self.udid = UserDefaults.standard.string(forKey: "idk_udid") ?? ""
        NotificationCenter.default.publisher(for: .udidReceived)
            .compactMap { $0.object as? String }
            .sink { [weak self] value in
                Task { @MainActor in
                    self?.setUDID(value)
                    await self?.checkSubscription()
                }
            }
            .store(in: &cancellables)
    }

    func setUDID(_ value: String) {
        let n = value.trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased().replacingOccurrences(of: " ", with: "")
        udid = n
        checkResult = nil
        error = nil
        UserDefaults.standard.set(n, forKey: "idk_udid")
    }

    func clearUDID() {
        stopPolling()
        udid = ""
        checkResult = nil
        error = nil
        UserDefaults.standard.removeObject(forKey: "idk_udid")
    }

    func isValidUDID(_ u: String) -> Bool {
        let patterns = ["^[0-9A-F]{8}-[0-9A-F]{16}$","^[0-9A-F]{40}$","^[0-9A-F]{24}$"]
        return patterns.contains { u.range(of: $0, options: .regularExpression) != nil }
    }

    func checkSubscription() async {
        if checkInFlight { return }
        guard !udid.isEmpty, isValidUDID(udid) else {
            error = L10n.shared.t("udid.invalid"); return
        }
        checkInFlight = true; isLoading = true; error = nil
        defer { isLoading = false; checkInFlight = false }
        do {
            checkResult = try await APIClient.shared.check(udid: udid)
        } catch {
            self.error = error.localizedDescription
            checkResult = nil
            stopPolling()
        }
    }

    func startPollingIfNeeded() {
        pollTask?.cancel()
        guard let r = checkResult, r.subscribed, !(r.installReady ?? false) else { return }
        pollTask = Task { [weak self] in
            for _ in 0..<30 {
                try? await Task.sleep(nanoseconds: 4_000_000_000)
                if Task.isCancelled { return }
                await self?.checkSubscription()
                if let r = self?.checkResult, (r.installReady ?? false) { return }
            }
        }
    }
    func stopPolling() { pollTask?.cancel(); pollTask = nil }

    var canOpenStore: Bool {
        guard let r = checkResult else { return false }
        return r.subscribed && (r.installReady ?? false)
    }

    func loadStoreIfNeeded() async {
        await UpdateGate.shared.check()
        updateRequired = UpdateGate.shared.updateRequired
        updateMessage = UpdateGate.shared.message
        if apps.isEmpty { apps = SourceAggregator.shared.loadCached() }
        if apps.isEmpty { await refreshApps() } else { Task { await refreshApps() } }
    }

    func refreshApps() async {
        if isLoadingApps { return }
        isLoadingApps = true
        appsError = nil
        defer { isLoadingApps = false }
        let all = await SourceAggregator.shared.fetchAll()
        if all.isEmpty {
            if apps.isEmpty { appsError = L10n.shared.t("store.empty") }
        } else {
            apps = all
            SourceAggregator.shared.saveCached(all)
        }
    }
}

extension SourceAggregator {
    func saveCached(_ apps: [StoreApp]) { saveCache(apps) }
}