import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var l10n: L10n
    var body: some View {
        TabView {
            StoreView()
                .tabItem { Label(l10n.t("tab.store"), systemImage: "square.grid.2x2.fill") }
            CertificatesView()
                .tabItem { Label(l10n.t("tab.certs"), systemImage: "checkmark.seal.fill") }
            SettingsView()
                .tabItem { Label(l10n.t("tab.settings"), systemImage: "gearshape.fill") }
        }
        .tint(Theme.accent)
    }
}