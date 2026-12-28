import SwiftUI

struct StoreView: View {
    @EnvironmentObject var state: AppState
    @EnvironmentObject var l10n: L10n
    @State private var query = ""

    var filtered: [StoreApp] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        if q.isEmpty { return state.apps }
        return state.apps.filter {
            $0.name.lowercased().contains(q) ||
            $0.id.lowercased().contains(q) ||
            $0.description.lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 12) {
                    if state.isLoadingApps && state.apps.isEmpty {
                        ProgressView(l10n.t("store.loading")).tint(.white).padding(.top, 60)
                    } else if let err = state.appsError {
                        errorView(err)
                    } else if filtered.isEmpty {
                        emptyView
                    } else {
                        ForEach(filtered) { app in
                            NavigationLink(value: app) { AppCard(app: app) }
                                .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 14).padding(.vertical, 12)
            }
            .background(Theme.bg)
            .navigationTitle(l10n.t("store.title"))
            .searchable(text: $query, prompt: l10n.t("store.search"))
            .refreshable { await state.refreshApps() }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { Task { await state.refreshApps() } } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
            .navigationDestination(for: StoreApp.self) { app in
                AppDetailView(app: app)
            }
        }
    }

    var emptyView: some View {
        VStack(spacing: 10) {
            Image(systemName: "tray").font(.system(size: 44)).foregroundColor(.gray)
            Text(l10n.t("store.empty")).foregroundColor(.gray)
        }
        .padding(.top, 80)
    }

    func errorView(_ msg: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "xmark.octagon.fill").font(.system(size: 44)).foregroundColor(.red)
            Text(msg).foregroundColor(.gray).font(.subheadline).multilineTextAlignment(.center)
            Button(l10n.t("store.retry")) { Task { await state.refreshApps() } }
                .padding(.horizontal, 24).padding(.vertical, 10)
                .background(Theme.card2).foregroundColor(.white).cornerRadius(10)
        }
        .padding(.top, 60)
    }
}

struct AppCard: View {
    let app: StoreApp
    var body: some View {
        HStack(spacing: 12) {
            AsyncImage(url: URL(string: app.iconURL)) { img in
                img.resizable().scaledToFill()
            } placeholder: {
                RoundedRectangle(cornerRadius: 14).fill(Theme.card3)
            }
            .frame(width: 60, height: 60)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.border, lineWidth: 1))

            VStack(alignment: .leading, spacing: 3) {
                Text(app.name).font(.system(size: 15, weight: .semibold)).foregroundColor(.white).lineLimit(1)
                Text(app.developer).font(.caption).foregroundColor(.gray).lineLimit(1)
                Text(app.subtitle).font(.caption2).foregroundColor(.gray.opacity(0.7)).lineLimit(1)
            }
            Spacer()
        }
        .padding(12).background(Theme.card).cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border, lineWidth: 1))
    }
}