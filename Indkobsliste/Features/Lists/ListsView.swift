import ShoppingDomain
import ShoppingFeatures
import SwiftUI

/// The front page with all lists.
struct ListsView: View {
    private enum EditorSheet: Identifiable {
        case newList
        case edit(ShoppingList)

        var id: String {
            switch self {
            case .newList: "new"
            case .edit(let list): list.id.uuidString
            }
        }

        var list: ShoppingList? {
            if case .edit(let list) = self { list } else { nil }
        }
    }

    private let store: ShoppingStore
    @State private var viewModel: ListsViewModel
    @State private var path: [ShoppingList.ID] = []
    @State private var editorSheet: EditorSheet?
    @State private var listToDelete: ShoppingList?

    init(store: ShoppingStore) {
        self.store = store
        _viewModel = State(initialValue: ListsViewModel(store: store))
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if viewModel.isSearching {
                    searchResults
                } else {
                    pinnedSection
                    otherListsSection
                    suggestionsSection
                }
            }
            .overlay { emptyState }
            .navigationTitle("Lister")
            .searchable(text: $viewModel.searchText, prompt: "Søg i lister og varer")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Ny liste", systemImage: "plus") { editorSheet = .newList }
                }
            }
            .navigationDestination(for: ShoppingList.ID.self) { listID in
                ListDetailView(store: store, listID: listID)
            }
        }
        .sheet(item: $editorSheet) { sheet in
            ListEditorView(store: store, list: sheet.list)
        }
        .confirmationDialog(
            "Slet liste?",
            isPresented: isConfirmingDelete,
            titleVisibility: .visible,
            presenting: listToDelete
        ) { list in
            Button("Slet \(list.name)", role: .destructive) { viewModel.delete(list) }
        } message: { list in
            Text("Listen og dens \(DanishText.itemCount(list.items.count)) bliver slettet. Det kan ikke fortrydes.")
        }
    }

    private var isConfirmingDelete: Binding<Bool> {
        Binding(
            get: { listToDelete != nil },
            set: { if !$0 { listToDelete = nil } }
        )
    }
}

// MARK: - Sections

extension ListsView {
    @ViewBuilder
    private var pinnedSection: some View {
        if let list = viewModel.pinnedList {
            Section {
                Button {
                    path.append(list.id)
                } label: {
                    PinnedListCard(list: list)
                }
                .buttonStyle(.plain)
                .contextMenu { listActions(for: list) }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.brand)
            }
        }
    }

    @ViewBuilder
    private var otherListsSection: some View {
        if !viewModel.otherLists.isEmpty {
            Section("Andre lister") {
                ForEach(viewModel.otherLists) { list in
                    NavigationLink(value: list.id) {
                        ListRow(list: list)
                    }
                    .contextMenu {
                        Button("Fremhæv", systemImage: "pin") { viewModel.pin(list) }
                        listActions(for: list)
                    }
                    .swipeActions {
                        Button("Slet", systemImage: "trash") { listToDelete = list }
                            .tint(.red)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var suggestionsSection: some View {
        if let pinnedList = viewModel.pinnedList, !viewModel.suggestions.isEmpty {
            Section {
                FlowLayout {
                    ForEach(viewModel.suggestions) { suggestion in
                        SuggestionChip(suggestion: suggestion) { viewModel.toggle(suggestion) }
                    }
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } header: {
                Text("Køber du tit")
            } footer: {
                Text("Tryk for at føje til \(pinnedList.name)")
            }
        }
    }

    private var searchResults: some View {
        ForEach(viewModel.searchResults) { result in
            NavigationLink(value: result.list.id) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(result.list.name)
                    if !result.items.isEmpty {
                        Text(DanishText.summary(of: result.items))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if viewModel.isSearching {
            if viewModel.searchResults.isEmpty {
                ContentUnavailableView.search(text: viewModel.searchText)
            }
        } else if viewModel.pinnedList == nil {
            ContentUnavailableView {
                Label("Ingen lister", systemImage: "basket")
            } actions: {
                Button("Lav en liste") { editorSheet = .newList }
                    .buttonStyle(.borderedProminent)
            }
        }
    }

    @ViewBuilder
    private func listActions(for list: ShoppingList) -> some View {
        Button("Rediger", systemImage: "pencil") { editorSheet = .edit(list) }
        Button("Slet", systemImage: "trash", role: .destructive) { listToDelete = list }
    }
}

#Preview {
    PreviewStore { ListsView(store: $0) }
}
