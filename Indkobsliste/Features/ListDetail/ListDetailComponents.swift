import ShoppingDomain
import ShoppingFeatures
import SwiftUI

struct ListHeader: View {
    let list: ShoppingList

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(list.statusText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            ProgressBar(value: list.progress)
        }
        .padding(.horizontal, 4)
    }
}

struct DepartmentHeader: View {
    let section: ListDetailViewModel.Section

    var body: some View {
        HStack(spacing: 10) {
            IconTile(symbolName: section.department.symbolName, color: section.department.fillColor, size: 28)
            Text(section.department.title)
                .font(.title3.bold())
                .foregroundStyle(Color.primary)
            Spacer()
            Text(section.openCount == 0 ? "Klar" : "\(section.openCount)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .textCase(nil)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Tapping anywhere on the row ticks the item off.
struct ItemRow: View {
    let item: ShoppingItem
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: 12) {
                TickMark(isOn: item.isPurchased)
                    .font(.title2)
                VStack(alignment: .leading, spacing: 1) {
                    Text(item.name)
                        .strikethrough(item.isPurchased)
                        .foregroundStyle(item.isPurchased ? Color.secondary : Color.primary)
                    if !item.note.isEmpty {
                        Text(item.note)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if item.isWeekly {
                    Image(systemName: "repeat")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("Købes hver uge")
                }
                Text(item.quantity.text)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(minHeight: Metrics.minimumTapSize)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(item.isPurchased ? .isSelected : [])
    }
}

/// The field at the bottom of the list. It keeps the keyboard open, so several
/// items can be typed in a row.
struct AddItemBar: View {
    @Binding var text: String
    let submit: () -> Void
    let showDetails: () -> Void

    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 4) {
            TextField("Tilføj vare", text: $text)
                .focused($isFocused)
                .submitLabel(.done)
                .onSubmit(add)
                .padding(.leading, 20)
            Button("Tilføj med detaljer", systemImage: "slider.horizontal.3", action: showDetails)
                .foregroundStyle(.secondary)
                .frame(width: Metrics.minimumTapSize, height: Metrics.minimumTapSize)
            Button(action: add) {
                Image(systemName: "plus")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: Metrics.minimumTapSize, height: Metrics.minimumTapSize)
                    .background(Color.brand, in: Circle())
            }
            .accessibilityLabel("Føj til listen")
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.plain)
        .padding(6)
        .background(.regularMaterial, in: Capsule())
        .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
    }

    private func add() {
        submit()
        isFocused = true
    }
}

struct ConfirmationToast: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.subheadline)
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(Color(hex: 0x3A3A3C), in: Capsule())
            .transition(.opacity)
    }
}
