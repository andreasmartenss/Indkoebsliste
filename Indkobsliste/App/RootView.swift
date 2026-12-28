import ShoppingDomain
import ShoppingFeatures
import SwiftUI

/// Loads the data and shows the app, or explains why it can't.
struct RootView: View {
    let store: ShoppingStore

    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        content
            .task { await store.load() }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active { store.reopenWeeklyItems() }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch store.phase {
        case .loading:
            ProgressView()
        case .ready:
            ListsView(store: store)
                .safeAreaInset(edge: .top) {
                    if store.hasSaveError {
                        SaveErrorBanner(retry: store.retrySave)
                    }
                }
        case .failed(let error):
            LoadErrorView(
                error: error,
                retry: { Task { await store.load() } },
                startOver: { Task { await store.startOver() } }
            )
        }
    }
}

private struct SaveErrorBanner: View {
    let retry: () -> Void

    var body: some View {
        HStack {
            Label("Dine ændringer er ikke gemt", systemImage: "exclamationmark.triangle.fill")
            Spacer()
            Button("Prøv igen", action: retry)
                .fontWeight(.semibold)
        }
        .font(.subheadline)
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Metrics.cardRadius))
        .padding(.horizontal)
    }
}

private struct LoadErrorView: View {
    let error: ShoppingRepositoryError
    let retry: () -> Void
    let startOver: () -> Void

    @State private var isConfirmingStartOver = false

    var body: some View {
        ContentUnavailableView {
            Label("Listerne kan ikke åbnes", systemImage: "exclamationmark.triangle")
        } description: {
            Text(explanation)
        } actions: {
            Button("Prøv igen", action: retry)
                .buttonStyle(.borderedProminent)
            if error == .corrupted {
                Button("Start forfra") { isConfirmingStartOver = true }
            }
        }
        .confirmationDialog(
            "Vil du starte med en tom liste?",
            isPresented: $isConfirmingStartOver,
            titleVisibility: .visible
        ) {
            Button("Start forfra", role: .destructive, action: startOver)
        } message: {
            Text("Den gamle fil bliver lagt til side og ikke slettet.")
        }
    }

    private var explanation: String {
        switch error {
        case .corrupted:
            "Filen med dine lister er beskadiget."
        case .newerVersion:
            "Listerne er gemt af en nyere version af appen. Opdater appen for at se dem."
        case .unavailable(let reason):
            reason
        }
    }
}
