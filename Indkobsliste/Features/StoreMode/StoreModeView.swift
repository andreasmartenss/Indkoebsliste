import ShoppingDomain
import ShoppingFeatures
import SwiftUI
import UIKit

/// Large rows and one department at a time, for use with one hand in the store.
struct StoreModeView: View {
    @State private var viewModel: StoreModeViewModel
    @Environment(\.dismiss) private var dismiss

    init(store: ShoppingStore, listID: ShoppingList.ID) {
        _viewModel = State(initialValue: StoreModeViewModel(store: store, listID: listID))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            StoreModeHeader(
                steps: viewModel.steps,
                totalText: viewModel.totalText,
                show: viewModel.show,
                close: { dismiss() }
            )
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.currentDepartment.title)
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                Text(viewModel.remainingText)
                    .foregroundStyle(.secondary)
            }
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(viewModel.items) { item in
                        StoreModeRow(item: item) { viewModel.toggle(item) }
                    }
                }
            }
            NextButton(
                nextAction: viewModel.nextAction,
                isHighlighted: viewModel.isDepartmentDone,
                action: performNextAction
            )
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color.screenBackground)
        .animation(.default, value: viewModel.currentDepartment)
        .sensoryFeedback(.selection, trigger: viewModel.totalText)
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func performNextAction() {
        switch viewModel.nextAction {
        case .goTo(let department): viewModel.show(department)
        case .finish: dismiss()
        }
    }
}

// MARK: - Components

private struct StoreModeHeader: View {
    let steps: [StoreModeViewModel.Step]
    let totalText: String
    let show: (Department) -> Void
    let close: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Button(action: close) {
                Image(systemName: "xmark")
                    .fontWeight(.semibold)
                    .frame(width: Metrics.minimumTapSize, height: Metrics.minimumTapSize)
                    .background(Color.card, in: Circle())
            }
            .accessibilityLabel("Afslut indkøb")

            HStack(spacing: 6) {
                ForEach(steps) { step in
                    Button {
                        show(step.department)
                    } label: {
                        ProgressBar(value: step.progress)
                            .opacity(step.isCurrent ? 1 : 0.55)
                            .frame(minHeight: Metrics.minimumTapSize)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(step.department.title)
                    .accessibilityAddTraits(step.isCurrent ? .isSelected : [])
                }
            }

            Text(totalText)
                .font(.headline)
                .monospacedDigit()
        }
        .buttonStyle(.plain)
    }
}

private struct StoreModeRow: View {
    let item: ShoppingItem
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name)
                        .font(.title2.weight(.semibold))
                        .strikethrough(item.isPurchased)
                        .foregroundStyle(item.isPurchased ? Color.secondary : Color.primary)
                    Text(details)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                TickMark(isOn: item.isPurchased)
                    .font(.system(size: 38, weight: .light))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .frame(minHeight: 92)
            .background(Color.card.opacity(item.isPurchased ? 0.5 : 1), in: RoundedRectangle(cornerRadius: 28))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(item.isPurchased ? .isSelected : [])
    }

    private var details: String {
        item.note.isEmpty ? item.quantity.text : "\(item.quantity.text), \(item.note)"
    }
}

private struct NextButton: View {
    let nextAction: StoreModeViewModel.NextAction
    /// True when everything here is bought, so moving on is the obvious thing to do.
    let isHighlighted: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 0) {
                    if case .goTo = nextAction {
                        Text("Næste afdeling")
                            .font(.subheadline)
                    }
                    Text(title)
                        .font(.title3.bold())
                }
                Spacer()
                Image(systemName: nextAction == .finish ? "checkmark" : "arrow.right")
                    .font(.title3.weight(.semibold))
            }
            .foregroundStyle(isHighlighted ? Color.white : Color.primary)
            .padding(.horizontal, 24)
            .frame(minHeight: 68)
            .background(isHighlighted ? Color.brand : Color.card, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var title: String {
        switch nextAction {
        case .goTo(let department): department.title
        case .finish: "Afslut indkøb"
        }
    }
}

#Preview {
    PreviewStore { StoreModeView(store: $0, listID: PreviewData.weeklyShopping.id) }
}
