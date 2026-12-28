import SwiftUI

@main
struct idkPlusApp: App {
    @StateObject private var state = AppState()
    @StateObject private var l10n = L10n.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(state)
                .environmentObject(l10n)
                .preferredColorScheme(.dark)
                .onOpenURL { url in
                    guard url.scheme?.lowercased() == "idkstore",
                          url.host?.lowercased() == "udid",
                          let v = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                            .queryItems?.first(where: { $0.name == "value" })?.value,
                          !v.isEmpty else { return }
                    let n = v.trimmingCharacters(in: .whitespacesAndNewlines)
                        .uppercased().replacingOccurrences(of: " ", with: "")
                    UserDefaults.standard.set(n, forKey: "idk_udid")
                    NotificationCenter.default.post(name: .udidReceived, object: n)
                }
        }
    }
}