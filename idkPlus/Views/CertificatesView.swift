import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct CertificatesView: View {
    @EnvironmentObject var l10n: L10n
    @StateObject private var store = CertificateStore.shared
    @State private var showImport = false
    @State private var selected: Certificate?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    if store.certificates.isEmpty {
                        emptyState
                    } else {
                        ForEach(store.certificates) { cert in
                            Button { selected = cert } label: { certRow(cert) }
                                .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 14).padding(.top, 10)
            }
            .background(Theme.bg)
            .navigationTitle(l10n.t("cert.title"))
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showImport = true } label: {
                        Image(systemName: "plus.circle.fill").foregroundColor(Theme.accent)
                    }
                }
            }
            .sheet(isPresented: $showImport) { ImportCertificateView() }
            .sheet(item: $selected) { cert in CertificateDetailView(certificate: cert) }
        }
    }

    var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.seal").font(.system(size: 54)).foregroundColor(.gray)
            Text(l10n.t("cert.empty")).font(.headline).foregroundColor(.white)
            Text(l10n.t("cert.empty.desc")).font(.subheadline).foregroundColor(.gray).multilineTextAlignment(.center).padding(.horizontal, 30)
            Button { showImport = true } label: {
                Label(l10n.t("cert.add"), systemImage: "plus")
                    .padding(.horizontal, 18).padding(.vertical, 12)
                    .background(Theme.accent).foregroundColor(.white).cornerRadius(12)
            }
            .padding(.top, 8)
        }
        .padding(.top, 70)
    }

    func certRow(_ cert: Certificate) -> some View {
        HStack(spacing: 12) {
            Image(systemName: cert.isExpired ? "xmark.seal.fill" : "checkmark.seal.fill")
                .font(.system(size: 26))
                .foregroundColor(cert.isExpired ? Theme.danger : (isExpiringSoon(cert) ? Theme.warning : Theme.success))
            VStack(alignment: .leading, spacing: 3) {
                Text(cert.name).font(.system(size: 15, weight: .semibold)).foregroundColor(.white).lineLimit(1)
                if let exp = cert.expiresAt {
                    Text("\(l10n.t("cert.expires")): \(dateString(exp))").font(.caption).foregroundColor(.gray)
                }
                if let days = cert.daysRemaining {
                    Text(days < 0 ? l10n.t("cert.expired") : l10n.f("cert.days_left", days))
                        .font(.caption2)
                        .foregroundColor(days < 0 ? Theme.danger : (days < 7 ? Theme.warning : Theme.success))
                }
            }
            Spacer()
            Image(systemName: "chevron.left").foregroundColor(.gray)
        }
        .padding(14).background(Theme.card).cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border, lineWidth: 1))
    }

    func isExpiringSoon(_ cert: Certificate) -> Bool {
        guard let d = cert.daysRemaining else { return false }
        return d >= 0 && d < 7
    }
    func dateString(_ d: Date) -> String {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .none; return f.string(from: d)
    }
}

struct ImportCertificateView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var l10n: L10n
    @State private var name = ""
    @State private var password = ""
    @State private var p12Data: Data?
    @State private var p12Name = ""
    @State private var provData: Data?
    @State private var provName = ""
    @State private var error: String?
    @State private var showP12Picker = false
    @State private var showProvPicker = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(l10n.t("cert.name")).font(.caption).foregroundColor(.gray)
                        TextField(l10n.t("cert.name"), text: $name)
                            .padding(12).background(Theme.bg).foregroundColor(.white).cornerRadius(10)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text(l10n.t("cert.password")).font(.caption).foregroundColor(.gray)
                        SecureField("••••••", text: $password)
                            .padding(12).background(Theme.bg).foregroundColor(.white).cornerRadius(10)
                    }
                    fileButton(title: l10n.t("cert.pick_p12"), subtitle: p12Name.isEmpty ? l10n.t("cert.p12") : p12Name) {
                        showP12Picker = true
                    }
                    fileButton(title: l10n.t("cert.pick_prov"), subtitle: provName.isEmpty ? l10n.t("cert.provision") : provName) {
                        showProvPicker = true
                    }
                    if let e = error {
                        Text(e).foregroundColor(Theme.danger).font(.caption)
                    }
                    Button(l10n.t("cert.import")) { doImport() }
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Theme.accent).foregroundColor(.white)
                        .cornerRadius(12).font(.system(size: 15, weight: .semibold))
                        .padding(.top, 6)
                }
                .padding(16)
            }
            .background(Theme.bg)
            .navigationTitle(l10n.t("cert.import_title"))
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(l10n.t("common.cancel")) { dismiss() }
                }
            }
            .fileImporter(isPresented: $showP12Picker, allowedContentTypes: [UTType(filenameExtension: "p12") ?? .data]) { result in
                handlePick(result, isP12: true)
            }
            .fileImporter(isPresented: $showProvPicker, allowedContentTypes: [UTType(filenameExtension: "mobileprovision") ?? .data]) { result in
                handlePick(result, isP12: false)
            }
        }
    }

    func fileButton(title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "doc.fill").foregroundColor(Theme.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).foregroundColor(.white).font(.system(size: 14, weight: .semibold))
                    Text(subtitle).foregroundColor(.gray).font(.caption).lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.left").foregroundColor(.gray)
            }
            .padding(14).background(Theme.card).cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    func handlePick(_ result: Result<URL, Error>, isP12: Bool) {
        if case .success(let url) = result {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            if let data = try? Data(contentsOf: url) {
                if isP12 { p12Data = data; p12Name = url.lastPathComponent }
                else { provData = data; provName = url.lastPathComponent }
            }
        }
    }

    func doImport() {
        error = nil
        guard let p12 = p12Data else { error = l10n.t("cert.error_files"); return }
        guard !password.isEmpty else { error = l10n.t("cert.error_password"); return }
        guard CertificateParser.validateP12(p12, password: password) else {
            error = l10n.t("cert.error_password"); return
        }
        var info = ProvisionInfo()
        if let prov = provData { info = CertificateParser.parseProvision(prov) ?? ProvisionInfo() }
        let cert = Certificate(
            name: name.trimmingCharacters(in: .whitespaces).isEmpty ? (info.name ?? "Certificate") : name,
            p12Data: p12, provisionData: provData, password: password,
            teamID: info.teamID, bundleID: info.bundleID, expiresAt: info.expiresAt,
            provisionUUID: info.uuid, platform: info.platform
        )
        CertificateStore.shared.add(cert)
        dismiss()
    }
}

struct CertificateDetailView: View {
    let certificate: Certificate
    @EnvironmentObject var l10n: L10n
    @Environment(\.dismiss) private var dismiss
    @State private var showPicker = false
    @State private var signing = false
    @State private var signError: String?
    @State private var signMessage: String?
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    infoRow(l10n.t("cert.team"), certificate.teamID ?? "-")
                    infoRow(l10n.t("cert.bundle"), certificate.bundleID ?? "-")
                    if let exp = certificate.expiresAt {
                        infoRow(l10n.t("cert.expires"), dateString(exp))
                        if let d = certificate.daysRemaining { infoRow(l10n.t("cert.days_left"), "\(d)") }
                    }
                    infoRow(l10n.t("cert.imported"), dateString(certificate.importedAt))

                    Button { showPicker = true } label: {
                        Label(signing ? l10n.t("cert.signing") : l10n.t("cert.sign_export"), systemImage: "signature")
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(Theme.accent).foregroundColor(.white)
                            .cornerRadius(12).font(.system(size: 15, weight: .semibold))
                    }
                    .disabled(signing)
                    .padding(.top, 6)

                    if let m = signMessage { Text(m).font(.caption).foregroundColor(Theme.blue) }
                    if let e = signError { Text(e).font(.caption).foregroundColor(Theme.danger) }

                    Button(role: .destructive) { confirmDelete = true } label: {
                        Label(l10n.t("cert.delete"), systemImage: "trash")
                            .frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(Theme.danger.opacity(0.15)).foregroundColor(.red)
                            .cornerRadius(12)
                    }
                    .padding(.top, 8)
                }
                .padding(16)
            }
            .background(Theme.bg)
            .navigationTitle(certificate.name)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button(l10n.t("common.close")) { dismiss() } }
            }
            .fileImporter(isPresented: $showPicker, allowedContentTypes: [UTType(filenameExtension: "ipa") ?? .data]) { result in
                if case .success(let url) = result { sign(ipaURL: url) }
            }
            .alert(l10n.t("cert.delete.confirm"), isPresented: $confirmDelete) {
                Button(l10n.t("cert.delete"), role: .destructive) {
                    CertificateStore.shared.remove(certificate)
                    dismiss()
                }
                Button(l10n.t("common.cancel"), role: .cancel) {}
            }
        }
    }

    func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundColor(.gray).font(.caption)
            Spacer()
            Text(value).foregroundColor(.white).font(.system(size: 13, design: .monospaced)).lineLimit(1).truncationMode(.middle)
        }
        .padding(12).background(Theme.card).cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border, lineWidth: 1))
    }

    func sign(ipaURL: URL) {
        signing = true
        signError = nil
        signMessage = l10n.t("cert.signing")
        Task {
            do {
                let scoped = ipaURL.startAccessingSecurityScopedResource()
                defer { if scoped { ipaURL.stopAccessingSecurityScopedResource() } }
                let ipaData = try Data(contentsOf: ipaURL)
                guard let prov = certificate.provisionData else {
                    throw RemoteSignError.failed(l10n.t("cert.provision_missing"))
                }
                let signedURL = try await RemoteSigner.shared.sign(
                    ipaData: ipaData,
                    ipaName: ipaURL.lastPathComponent,
                    p12Data: certificate.p12Data,
                    provisionData: prov,
                    password: certificate.password,
                    bundleId: certificate.bundleID ?? "com.idk.store",
                    appName: ipaURL.deletingPathExtension().lastPathComponent,
                    progress: { signMessage = $0 }
                )
                signMessage = l10n.t("cert.sign_success")
                if let ota = Config.otaURL(
                    ipa: signedURL,
                    bundleId: certificate.bundleID ?? "com.idk.store",
                    version: "1.0",
                    title: ipaURL.deletingPathExtension().lastPathComponent
                ) {
                    await MainActor.run { UIApplication.shared.open(ota) }
                }
            } catch {
                signError = error.localizedDescription
            }
            signing = false
        }
    }

    func dateString(_ d: Date) -> String {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .none; return f.string(from: d)
    }
}