import SwiftUI

struct RootView: View {
    @EnvironmentObject var state: AppState
    @EnvironmentObject var l10n: L10n

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            content
        }
        .onAppear {
            if !state.udid.isEmpty { Task { await state.checkSubscription() } }
        }
    }

    @ViewBuilder private var content: some View {
        if state.udid.isEmpty || !state.isValidUDID(state.udid) {
            UDIDEntryView()
        } else if state.checkResult == nil {
            if let err = state.error, !state.isLoading {
                ErrorGateView(message: err)
            } else {
                LoadingGateView()
            }
        } else if !state.canOpenStore {
            SubscriptionView()
        } else if state.updateRequired {
            UpdateRequiredView(message: state.updateMessage)
        } else {
            MainTabView().task { await state.loadStoreIfNeeded() }
        }
    }
}

struct LoadingGateView: View {
    @EnvironmentObject var l10n: L10n
    var body: some View {
        VStack(spacing: 14) {
            ProgressView().tint(.white)
            Text(l10n.t("loading.checking")).foregroundColor(.white).font(.subheadline)
        }
    }
}

struct ErrorGateView: View {
    let message: String
    @EnvironmentObject var state: AppState
    @EnvironmentObject var l10n: L10n
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "xmark.octagon.fill").font(.system(size: 44)).foregroundColor(Theme.danger)
            Text(message).foregroundColor(.gray).font(.subheadline).multilineTextAlignment(.center).padding(.horizontal, 30)
            Button(l10n.t("sub.retry")) { Task { await state.checkSubscription() } }
                .padding(.horizontal, 24).padding(.vertical, 10)
                .background(Theme.card2).foregroundColor(.white).cornerRadius(10)
        }
    }
}