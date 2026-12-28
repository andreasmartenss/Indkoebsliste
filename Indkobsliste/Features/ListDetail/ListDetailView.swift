import Accessibility
import ShoppingDomain
import ShoppingFeatures
import SwiftUI

/// One list, grouped by department, with a field for adding items at the bottom.
struct ListDetailView: View {
    private enum Sheet: Identifiable {
        case newItem(name: String)
        case editItem(ShoppingItem)
        case editList(ShoppingList)

        var id: String {
            switch self {
            case .newItem: "new"
            case .editItem(let item): item.id.uuidString
            case .editList(let list): list.id.uuidString
            }
        }
    }

    private static let confirmationDuration: Duration = .seconds(2.5)

    private let store: ShoppingStore
    @State private var viewModel: ListDetailViewModel
    @State private var sheet: Sheet?
    @State private var isShopping = false

    init(store: ShoppingStore, listID: ShoppingList.ID) {
        self.store = store
        _viewModel = State(initialValue: ListDetailViewModel(store: store, listID: listID))
    }

    var body: some View {
        if let list = viewModel.list {
            content(for: list)
        } else {
            ContentUnavailableView("Listen findes ikke længere", systemImage: "basket")
        }
    }

    private func content(for list: ShoppingList) -> some View {
        List {
            ListHeader(list: list)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            ForEach(viewModel.sections) { section in
                Section {
                    ForEach(section.items, content: row)
                } header: {
                    DepartmentHeader(section: section)
                }
            }
        }
        .animation(.default, value: viewModel.sections)
        .sensoryFeedback(.selection, trigger: list.purchasedCount)
        .overlay {
            if list.items.isEmpty {
                ContentUnavailableView(
                    "Listen er tom",
                    systemImage: "basket",
                    description: Text("Skriv den første vare nederst.")
                )
            }
        }
        .safeAreaInset(edge: .bottom) { addItemBar }
        .navigationTitle(list.name)
        .toolbar { toolbarItems(for: list) }
        .sheet(item: $sheet, content: sheetContent)
        .fullScreenCover(isPresented: $isShopping) {
            StoreModeView(store: store, listID: list.id)
        }
    }
}

// MARK: - Parts

extension ListDetailView {
    private func row(for item: ShoppingItem) -> some View {
        ItemRow(item: item) { viewModel.toggle(item) }
            .swipeActions(edge: .trailing) {
                Button("Slet", systemImage: "trash", role: .destructive) { viewModel.delete(item) }
                Button("Rediger", systemImage: "pencil") { sheet = .editItem(item) }
                    .tint(.blue)
            }
            .contextMenu {
                Button("Rediger", systemImage: "pencil") { sheet = .editItem(item) }
                Button("Slet", systemImage: "trash", role: .destructive) { viewModel.delete(item) }
            }
    }

    private var addItemBar: some View {
        VStack(spacing: 10) {
            if let confirmation = viewModel.confirmation {
                ConfirmationToast(message: confirmation)
                    .task(id: confirmation) {
                        AccessibilityNotification.Announcement(confirmation).post()
                        do {
                            try await Task.sleep(for: Self.confirmationDuration)
                            viewModel.confirmation = nil
                        } catch {
                            // Replaced by a newer message, which runs its own timer.
                        }
                    }
            }
            AddItemBar(
                text: $viewModel.draft,
                submit: viewModel.submitDraft,
                showDetails: {
                    sheet = .newItem(name: viewModel.draft)
                    viewModel.draft = ""
                }
            )
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
        .animation(.snappy, value: viewModel.confirmation)
    }

    @ToolbarContentBuilder
    private func toolbarItems(for list: ShoppingList) -> some ToolbarContent {
        ToolbarItem(placement: .secondaryAction) {
            Toggle("Skjul købte varer", systemImage: "line.3.horizontal.decrease", isOn: $viewModel.hidesPurchased)
        }
        ToolbarItem(placement: .secondaryAction) {
            Button("Fjern købte varer", systemImage: "checkmark.circle", action: viewModel.removePurchased)
                .disabled(!viewModel.canRemovePurchased)
        }
        ToolbarItem(placement: .secondaryAction) {
            ShareLink("Send listen", item: list.shareText)
        }
        ToolbarItem(placement: .secondaryAction) {
            Button("Rediger liste", systemImage: "pencil") { sheet = .editList(list) }
        }
        ToolbarItem(placement: .primaryAction) {
            Button("Start indkøb") { isShopping = true }
                .fontWeight(.semibold)
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .disabled(!viewModel.canStartShopping)
        }
    }

    @ViewBuilder
    private func sheetContent(for sheet: Sheet) -> some View {
        switch sheet {
        case .newItem(let name):
            ItemEditorView(store: store, listID: viewModel.listID, name: name)
        case .editItem(let item):
            ItemEditorView(store: store, listID: viewModel.listID, item: item)
        case .editList(let list):
            ListEditorView(store: store, list: list)
        }
    }
}

#Preview {
    PreviewStore { store in
        NavigationStack {
            ListDetailView(store: store, listID: PreviewData.weeklyShopping.id)
        }
    }
}
