import ShoppingDomain
import ShoppingFeatures
import SwiftUI

/// The large green card for the highlighted list.
struct PinnedListCard: View {
    let list: ShoppingList

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(list.name)
                        .font(.title2.bold())
                    Text(DanishText.day(list.date))
                        .font(.subheadline)
                }
                Spacer()
                ProgressRing(value: list.progress, label: "\(list.openItems.count)")
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(list.statusText)
                    .font(.subheadline)
                if !list.openItems.isEmpty {
                    Text(DanishText.summary(of: list.openItems))
                        .font(.headline)
                }
            }
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

struct ListRow: View {
    let list: ShoppingList

    var body: some View {
        HStack(spacing: 14) {
            IconTile(symbolName: list.symbol.symbolName, color: list.symbol.fillColor, size: 34)
            VStack(alignment: .leading, spacing: 1) {
                Text(list.name)
                Text(DanishText.day(list.date))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(list.openItems.count)")
                .foregroundStyle(.secondary)
                .accessibilityLabel("\(DanishText.itemCount(list.openItems.count)) tilbage")
        }
        .padding(.vertical, 4)
    }
}

struct SuggestionChip: View {
    let suggestion: ListsViewModel.Suggestion
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(suggestion.name, systemImage: suggestion.isOnList ? "checkmark" : "plus")
                .font(.callout.weight(.medium))
                .foregroundStyle(suggestion.isOnList ? Color.white : Color.primary)
                .padding(.horizontal, 16)
                .frame(minHeight: Metrics.minimumTapSize)
                .background(suggestion.isOnList ? Color.brand : Color.card, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(suggestion.isOnList ? .isSelected : [])
    }
}
