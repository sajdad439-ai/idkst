import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject var state: AppState
    @EnvironmentObject var l10n: L10n

    var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section(l10n.t("settings.account")) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(l10n.t("sub.udid")).font(.caption).foregroundColor(.gray)
                            Text(state.udid).font(.system(.caption, design: .monospaced)).foregroundColor(.white).lineLimit(1).truncationMode(.middle)
                        }
                        Spacer()
                        Button { UIPasteboard.general.string = state.udid } label: {
                            Image(systemName: "doc.on.doc.fill").foregroundColor(Theme.accent)
                        }
                    }
                    Button(l10n.t("settings.logout")) { state.clearUDID() }.foregroundColor(.red)
                }
                Section(l10n.t("settings.language")) {
                    NavigationLink(l10n.t("settings.language")) { LanguageView() }
                }
                Section(l10n.t("settings.cache")) {
                    Button(l10n.t("settings.clear_cache")) { clearCache() }
                }
                Section(l10n.t("settings.privacy")) {
                    NavigationLink(l10n.t("settings.terms")) { TermsView() }
                    NavigationLink(l10n.t("settings.privacy")) { PrivacyView() }
                }
                Section(l10n.t("settings.about")) {
                    NavigationLink(l10n.t("settings.developer")) { DeveloperView() }
                    NavigationLink(l10n.t("settings.about")) { AboutView() }
                    HStack {
                        Text(l10n.t("settings.version")).foregroundColor(.gray)
                        Spacer()
                        Text(appVersion).foregroundColor(.white).font(.system(size: 13, design: .monospaced))
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.bg)
            .navigationTitle(l10n.t("settings.title"))
        }
    }

    func clearCache() {
        let fm = FileManager.default
        if let dir = fm.urls(for: .cachesDirectory, in: .userDomainMask).first {
            try? fm.removeItem(at: dir.appendingPathComponent("apps_cache.json"))
            try? fm.removeItem(at: dir.appendingPathComponent("translations.json"))
            try? fm.removeItem(at: dir.appendingPathComponent("l10n_cache.json"))
        }
    }
}

struct LanguageView: View {
    @EnvironmentObject var l10n: L10n
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        List {
            ForEach(L10n.supported, id: \.self) { code in
                Button {
                    l10n.language = code
                    dismiss()
                } label: {
                    HStack {
                        Text(L10n.nativeNames[code] ?? code).foregroundColor(.white)
                        Spacer()
                        if l10n.language == code {
                            Image(systemName: "checkmark").foregroundColor(Theme.accent)
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.bg)
        .navigationTitle(l10n.t("settings.language"))
    }
}