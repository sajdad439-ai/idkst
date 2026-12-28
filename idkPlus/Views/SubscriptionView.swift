import SwiftUI
import UIKit

struct SubscriptionView: View {
    @EnvironmentObject var state: AppState
    @EnvironmentObject var l10n: L10n

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                udidCard
                if state.isLoading && state.checkResult == nil {
                    loadingCard
                } else if let error = state.error {
                    errorCard(error)
                } else if let result = state.checkResult {
                    resultCard(result)
                }
                Button(l10n.t("sub.change")) { state.clearUDID() }
                    .font(.footnote).foregroundColor(.gray).padding(.top, 4)
            }
            .padding(.horizontal, 16).padding(.top, 24)
        }
    }

    var udidCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(l10n.t("sub.udid")).font(.caption).foregroundColor(.gray)
            HStack(spacing: 8) {
                Text(state.udid).font(.system(.footnote, design: .monospaced))
                    .foregroundColor(.white).lineLimit(1).truncationMode(.middle)
                Spacer()
                Button {
                    UIPasteboard.general.string = state.udid
                } label: {
                    Image(systemName: "doc.on.doc.fill").foregroundColor(Theme.accent).font(.system(size: 16))
                }
            }
        }
        .padding(16).background(Theme.card).cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border, lineWidth: 1))
    }

    var loadingCard: some View {
        HStack(spacing: 12) {
            ProgressView().tint(.white)
            Text(l10n.t("sub.loading")).foregroundColor(.white).font(.subheadline)
            Spacer()
        }
        .padding(16).background(Theme.card).cornerRadius(16)
    }

    func errorCard(_ message: String) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: "xmark.circle.fill").foregroundColor(.red).font(.title3)
                VStack(alignment: .leading, spacing: 2) {
                    Text(l10n.t("sub.error")).font(.headline).foregroundColor(.white)
                    Text(message).font(.caption).foregroundColor(.gray)
                }
                Spacer()
            }
            Button { Task { await state.checkSubscription() } } label: {
                Label(l10n.t("sub.retry"), systemImage: "arrow.clockwise")
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(Theme.card2).foregroundColor(.white).cornerRadius(10)
            }
        }
        .padding(16).background(Theme.danger.opacity(0.15)).cornerRadius(16)
    }

    @ViewBuilder func resultCard(_ result: CheckResult) -> some View {
        if result.subscribed && (result.installReady ?? false) {
            readyCard(result)
        } else if result.subscribed {
            pendingCard(result)
        } else {
            notSubscribedCard(result)
        }
    }

    func readyCard(_ result: CheckResult) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill").foregroundColor(Theme.success).font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(l10n.t("sub.ready")).font(.headline).foregroundColor(.white)
                    Text(l10n.f("sub.ready.desc", result.name ?? "")).font(.caption).foregroundColor(.gray)
                }
                Spacer()
            }
            Button { UIApplication.shared.open(Config.downloadURL(udid: state.udid)) } label: {
                Label(l10n.t("sub.install"), systemImage: "arrow.down.app.fill")
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Theme.accent).foregroundColor(.white)
                    .cornerRadius(12).font(.system(size: 15, weight: .semibold))
            }
        }
        .padding(16).background(Theme.success.opacity(0.1)).cornerRadius(16)
        .onAppear { state.stopPolling() }
    }

    func pendingCard(_ result: CheckResult) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                ProgressView().tint(Theme.blue)
                VStack(alignment: .leading, spacing: 2) {
                    Text(result.signState == "error" ? l10n.t("sub.sign_error") : l10n.t("sub.pending"))
                        .font(.headline).foregroundColor(.white)
                    Text(result.signError ?? l10n.t("sub.signing")).font(.caption).foregroundColor(.gray)
                }
                Spacer()
            }
            Button { Task { await state.checkSubscription() } } label: {
                Label(l10n.t("sub.update"), systemImage: "arrow.clockwise")
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(Theme.card2).foregroundColor(.white).cornerRadius(10)
            }
        }
        .padding(16).background(Theme.blue.opacity(0.1)).cornerRadius(16)
        .onAppear { state.startPollingIfNeeded() }
    }

    func notSubscribedCard(_ result: CheckResult) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "xmark.circle.fill").foregroundColor(Theme.warning).font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(statusTitle(result.status)).font(.headline).foregroundColor(.white)
                    Text(statusDesc(result.status)).font(.caption).foregroundColor(.gray)
                }
                Spacer()
            }
            Button {
                UIPasteboard.general.string = state.udid
            } label: {
                Label(l10n.t("sub.copy"), systemImage: "doc.on.doc.fill")
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(Theme.card2).foregroundColor(.white).cornerRadius(10)
            }
            Button { UIApplication.shared.open(Config.developerTelegramURL) } label: {
                Label(l10n.t("sub.contact"), systemImage: "message.fill")
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Theme.accent).foregroundColor(.white)
                    .cornerRadius(12).font(.system(size: 15, weight: .semibold))
            }
        }
        .padding(16).background(Theme.warning.opacity(0.1)).cornerRadius(16)
    }

    func statusTitle(_ status: String) -> String {
        switch status {
        case "revoked": return l10n.t("sub.revoked")
        case "suspended": return l10n.t("sub.suspended")
        case "expired": return l10n.t("sub.expired")
        default: return l10n.t("sub.not_subscribed")
        }
    }
    func statusDesc(_ status: String) -> String {
        switch status {
        case "revoked": return l10n.t("sub.revoked.desc")
        case "suspended": return l10n.t("sub.suspended.desc")
        case "expired": return l10n.t("sub.expired.desc")
        default: return l10n.t("sub.not_subscribed.desc")
        }
    }
}