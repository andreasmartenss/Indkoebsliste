import ShoppingDomain
import ShoppingFeatures
import SwiftUI

/// The sheet for creating or changing a list.
struct ListEditorView: View {
    @State private var viewModel: ListEditorViewModel
    @Environment(\.dismiss) private var dismiss

    init(store: ShoppingStore, list: ShoppingList? = nil) {
        _viewModel = State(initialValue: ListEditorViewModel(store: store, list: list))
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Navn", text: $viewModel.name)
                    .font(.title3.weight(.semibold))

                Picker("Ikon", selection: $viewModel.symbol) {
                    ForEach(ListSymbol.allCases, id: \.self) { symbol in
                        Label(symbol.title, systemImage: symbol.symbolName).tag(symbol)
                    }
                }

                Section {
                    Toggle("Dato", isOn: $viewModel.hasDate.animation())
                        .tint(.brand)
                    if viewModel.hasDate {
                        DatePicker("Handles den", selection: $viewModel.date, displayedComponents: .date)
                    }
                }
            }
            .navigationTitle(viewModel.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuller") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Gem") {
                        viewModel.save()
                        dismiss()
                    }
                    .disabled(!viewModel.canSave)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    PreviewStore { ListEditorView(store: $0) }
}
