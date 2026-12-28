import ShoppingDomain
import ShoppingFeatures
import SwiftUI

/// The sheet for creating or changing an item.
struct ItemEditorView: View {
    @State private var viewModel: ItemEditorViewModel
    @Environment(\.dismiss) private var dismiss

    init(store: ShoppingStore, listID: ShoppingList.ID, item: ShoppingItem? = nil, name: String = "") {
        _viewModel = State(
            initialValue: ItemEditorViewModel(store: store, listID: listID, item: item, name: name)
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                nameSection
                quantitySection
                departmentSection
                Toggle("Køb hver uge", isOn: $viewModel.isWeekly)
                    .tint(.brand)
            }
            .navigationTitle(viewModel.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuller") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Gem") {
                        if viewModel.save() { dismiss() }
                    }
                    .disabled(!viewModel.canSave)
                }
            }
        }
    }
}

// MARK: - Sections

extension ItemEditorView {
    private var nameSection: some View {
        Section {
            TextField("Navn", text: $viewModel.name)
                .font(.title3.weight(.semibold))
            TextField("Note, fx mærke eller tilbud", text: $viewModel.note)
        } footer: {
            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
            }
        }
    }

    private var quantitySection: some View {
        Section {
            HStack(spacing: 4) {
                Text("Antal")
                Spacer()
                RoundButton(title: "Færre", symbolName: "minus", action: viewModel.decreaseAmount)
                Text(viewModel.quantity.amountText)
                    .font(.title.bold())
                    .monospacedDigit()
                    .frame(minWidth: 76)
                RoundButton(title: "Flere", symbolName: "plus", action: viewModel.increaseAmount)
            }
            Picker("Enhed", selection: unit) {
                ForEach(MeasurementUnit.allCases, id: \.self) { unit in
                    Text(unit.title).tag(unit)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private var departmentSection: some View {
        Section("Afdeling") {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(Department.allCases, id: \.self) { department in
                    DepartmentTile(
                        department: department,
                        isSelected: department == viewModel.department,
                        action: { viewModel.choose(department) }
                    )
                }
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }

    private var unit: Binding<MeasurementUnit> {
        Binding(
            get: { viewModel.quantity.unit },
            set: { viewModel.choose($0) }
        )
    }
}

// MARK: - Components

private struct RoundButton: View {
    let title: String
    let symbolName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbolName)
                .fontWeight(.semibold)
                .frame(width: Metrics.minimumTapSize, height: Metrics.minimumTapSize)
                .background(Color.track, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

private struct DepartmentTile: View {
    let department: Department
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading) {
                Image(systemName: department.symbolName)
                    .font(.title2)
                    .foregroundStyle(isSelected ? Color.white : department.iconColor)
                Spacer(minLength: 8)
                Text(department.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isSelected ? Color.white : Color.primary)
                    .minimumScaleFactor(0.8)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 104, alignment: .leading)
            .background(
                isSelected ? department.fillColor : Color.card,
                in: RoundedRectangle(cornerRadius: 22)
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    PreviewStore { store in
        ItemEditorView(store: store, listID: PreviewData.weeklyShopping.id, name: "Ost")
    }
}
