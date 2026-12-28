import SwiftUI
import UIKit

struct UDIDEntryView: View {
    @EnvironmentObject var state: AppState
    @EnvironmentObject var l10n: L10n
    @State private var manual = ""
    @State private var showHint = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header
                profileCard
                divider
                manualCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 24)
        }
    }

    var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "bag.fill").font(.system(size: 48)).foregroundColor(Theme.accent)
            Text(l10n.t("onboard.title")).font(.title2.bold()).foregroundColor(.white)
            Text(l10n.t("onboard.subtitle")).font(.subheadline).foregroundColor(.gray)
        }
        .padding(.bottom, 10)
    }

    var profileCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(l10n.t("onboard.auto.title"), systemImage: "wand.and.stars")
                .font(.headline).foregroundColor(.white)
            Text(l10n.t("onboard.auto.desc"))
                .font(.caption).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true)
            Button { UIApplication.shared.open(Config.profileURL) } label: {
                Label(l10n.t("onboard.auto.button"), systemImage: "arrow.down.circle.fill")
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Theme.accent).foregroundColor(.white)
                    .cornerRadius(12).font(.system(size: 15, weight: .semibold))
            }
        }
        .padding(16).background(Theme.card).cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border, lineWidth: 1))
    }

    var divider: some View {
        HStack {
            Rectangle().fill(Theme.border).frame(height: 1)
            Text(l10n.t("onboard.or")).font(.caption).foregroundColor(.gray)
            Rectangle().fill(Theme.border).frame(height: 1)
        }
    }

    var manualCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(l10n.t("onboard.manual.title"), systemImage: "keyboard")
                .font(.headline).foregroundColor(.white)
            HStack(spacing: 8) {
                TextField(l10n.t("onboard.manual.placeholder"), text: $manual)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(.footnote, design: .monospaced))
                    .padding(12).background(Theme.bg).foregroundColor(.white).cornerRadius(10)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(borderColor, lineWidth: 1))
                    .onChange(of: manual) { _, _ in showHint = true }
                Button {
                    if let s = UIPasteboard.general.string { manual = s; showHint = true }
                } label: {
                    Image(systemName: "doc.on.clipboard").font(.system(size: 18)).foregroundColor(.white)
                        .frame(width: 44, height: 44).background(Theme.card2).cornerRadius(10)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border, lineWidth: 1))
                }
            }
            if showHint && !manual.isEmpty {
                Label(canSubmit ? l10n.t("onboard.manual.valid") : l10n.t("onboard.manual.invalid"),
                      systemImage: canSubmit ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .font(.caption).foregroundColor(canSubmit ? Theme.success : Theme.warning)
            }
            Button {
                state.setUDID(manual)
                Task { await state.checkSubscription() }
            } label: {
                Label(l10n.t("onboard.manual.check"), systemImage: "magnifyingglass")
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Theme.card2).foregroundColor(canSubmit ? .white : .gray)
                    .cornerRadius(12).font(.system(size: 15, weight: .semibold))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border, lineWidth: 1))
            }
            .disabled(!canSubmit)
        }
        .padding(16).background(Theme.card).cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border, lineWidth: 1))
    }

    var normalizedManual: String {
        manual.trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased().replacingOccurrences(of: " ", with: "")
    }
    var canSubmit: Bool { state.isValidUDID(normalizedManual) }
    var borderColor: Color {
        if manual.isEmpty { return Theme.border }
        return canSubmit ? Theme.success.opacity(0.6) : Theme.danger.opacity(0.6)
    }
}