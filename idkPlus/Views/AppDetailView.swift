import SwiftUI
import UIKit

struct AppDetailView: View {
    let app: StoreApp
    @EnvironmentObject var l10n: L10n
    @State private var desc: String?
    @State private var translating = false
    @State private var signing = false
    @State private var signMessage: String?
    @State private var signError: String?
    @StateObject private var certStore = CertificateStore.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                devBadge
                header
                banner
                descriptionCard
                versionsCard
                if !certStore.certificates.isEmpty {
                    signCard
                }
            }
            .padding(14)
        }
        .background(Theme.bg)
        .navigationTitle(app.name)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: l10n.language) { await loadTranslation() }
    }

    var devBadge: some View {
        HStack(spacing: 10) {
            AsyncImage(url: URL(string: Config.devBadge)) { img in
                img.resizable().scaledToFill()
            } placeholder: { Circle().fill(Theme.card3) }
            .frame(width: 30, height: 30)
            .clipShape(Circle())
            .overlay(Circle().stroke(Theme.border2, lineWidth: 1))
            Text(l10n.t("app.uploaded_by")).font(.system(size: 13, weight: .semibold)).foregroundColor(.white)
            Spacer()
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(Theme.card)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.accent.opacity(0.5), lineWidth: 1))
        .cornerRadius(12)
    }

    var header: some View {
        HStack(spacing: 14) {
            AsyncImage(url: URL(string: app.iconURL)) { img in
                img.resizable().scaledToFill()
            } placeholder: { RoundedRectangle(cornerRadius: 16).fill(Theme.card3) }
            .frame(width: 72, height: 72)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border, lineWidth: 1))

            VStack(alignment: .leading, spacing: 4) {
                Text(app.name).font(.title3.bold()).foregroundColor(.white).lineLimit(2)
                Text(app.developer).font(.subheadline).foregroundColor(.gray)
                if let v = app.latestVersion?.version {
                    Text("v\(v)").font(.caption).foregroundColor(.gray.opacity(0.8))
                }
            }
            Spacer()
        }
        .padding(14).background(Theme.card).cornerRadius(16)
    }

    var banner: some View {
        TabView {
            ForEach(app.screenshots, id: \.self) { url in
                AsyncImage(url: URL(string: url)) { img in
                    img.resizable().scaledToFill()
                } placeholder: { Rectangle().fill(Theme.card2) }
                .frame(height: 200).clipped().cornerRadius(16)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .always))
        .frame(height: 220).cornerRadius(16)
    }

    var descriptionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(l10n.t("app.description")).font(.headline).foregroundColor(.white)
            if translating {
                ProgressView(l10n.t("app.translating")).tint(.white)
            } else {
                Text(desc ?? app.description).font(.subheadline).foregroundColor(.gray).lineSpacing(4)
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card).cornerRadius(16)
    }

    var versionsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(l10n.t("app.versions")).font(.headline).foregroundColor(.white)
            ForEach(app.versions, id: \.self) { v in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("v\(v.version ?? "-")").foregroundColor(.white).font(.system(size: 14, weight: .semibold))
                        if let s = v.size { Text("\(s / 1024 / 1024) MB").font(.caption2).foregroundColor(.gray) }
                    }
                    Spacer()
                    if let urlStr = v.downloadURL, let url = URL(string: urlStr) {
                        Button(l10n.t("app.install")) { UIApplication.shared.open(url) }
                            .font(.caption.bold()).padding(.horizontal, 12).padding(.vertical, 7)
                            .background(Theme.accent).foregroundColor(.white).cornerRadius(9)
                        Button { UIPasteboard.general.string = urlStr } label: {
                            Image(systemName: "doc.on.doc").foregroundColor(.white)
                                .padding(8).background(Theme.card2).cornerRadius(9)
                        }
                    }
                }
                .padding(10).background(Theme.bg).cornerRadius(10)
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card).cornerRadius(16)
    }

    var signCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(l10n.t("app.sign_with_cert")).font(.headline).foregroundColor(.white)
            Text("يوقّع التطبيق عبر خادم zsign الخاص بك (\(Config.signerBase)) ثم يثبّته مباشرة.")
                .font(.caption).foregroundColor(.gray)
            if let m = signMessage { Text(m).font(.caption).foregroundColor(Theme.blue) }
            if let e = signError { Text(e).font(.caption).foregroundColor(Theme.danger) }
            Menu {
                ForEach(certStore.certificates) { c in
                    Button(c.name) { Task { await signAndInstall(cert: c) } }
                }
            } label: {
                Label(signing ? l10n.t("cert.signing") : l10n.t("app.sign_with_cert"), systemImage: "signature")
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(Theme.accent).foregroundColor(.white).cornerRadius(12)
            }
            .disabled(signing)
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card).cornerRadius(16)
    }

    func signAndInstall(cert: Certificate) async {
        signing = true
        signError = nil
        signMessage = l10n.t("cert.signing")
        defer { signing = false }
        do {
            guard let v = app.latestVersion, let urlStr = v.downloadURL else {
                throw RemoteSignError.missingIPA
            }
            let ipaData = try await RemoteSigner.shared.downloadIPA(from: urlStr)
            guard let prov = cert.provisionData else {
                throw RemoteSignError.failed(l10n.t("cert.provision_missing"))
            }
            let signedURL = try await RemoteSigner.shared.sign(
                ipaData: ipaData,
                ipaName: "app.ipa",
                p12Data: cert.p12Data,
                provisionData: prov,
                password: cert.password,
                bundleId: cert.bundleID ?? app.id,
                appName: app.name,
                progress: { signMessage = $0 }
            )
            signMessage = l10n.t("cert.sign_success")
            if let ota = Config.otaURL(
                ipa: signedURL,
                bundleId: cert.bundleID ?? app.id,
                version: v.version ?? "1.0",
                title: app.name
            ) {
                await MainActor.run { UIApplication.shared.open(ota) }
            }
        } catch {
            signError = error.localizedDescription
        }
    }

    func loadTranslation() async {
        guard !app.description.isEmpty else { return }
        translating = true
        defer { translating = false }
        let lang = l10n.language
        let tr = await Translator.shared.translate(app.description, to: lang == "en" ? "en" : lang)
        desc = tr
    }
}