import SwiftUI

/// A white icon on a coloured, rounded square.
struct IconTile: View {
    let symbolName: String
    let color: Color
    @ScaledMetric private var size: CGFloat

    init(symbolName: String, color: Color, size: CGFloat = 30) {
        self.symbolName = symbolName
        self.color = color
        _size = ScaledMetric(wrappedValue: size)
    }

    var body: some View {
        Image(systemName: symbolName)
            .font(.system(size: size * 0.5, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color, in: RoundedRectangle(cornerRadius: size * 0.32))
            .accessibilityHidden(true)
    }
}

/// The round tick in front of an item.
struct TickMark: View {
    let isOn: Bool

    var body: some View {
        if isOn {
            Image(systemName: "checkmark.circle.fill")
                .symbolRenderingMode(.palette)
                .foregroundStyle(Color.onProgress, Color.progress)
        } else {
            Image(systemName: "circle")
                .foregroundStyle(.tertiary)
        }
    }
}

struct ProgressBar: View {
    /// From 0 to 1.
    let value: Double

    var body: some View {
        GeometryReader { geometry in
            Capsule()
                .fill(Color.track)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(Color.progress)
                        .frame(width: geometry.size.width * value)
                }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }
}

struct ProgressRing: View {
    /// From 0 to 1.
    let value: Double
    let label: String

    var body: some View {
        ZStack {
            Circle()
                .stroke(.white.opacity(0.28), lineWidth: 6)
            Circle()
                .trim(from: 0, to: value)
                .stroke(.white, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text(label)
                .font(.headline)
                .minimumScaleFactor(0.6)
                .padding(8)
        }
        .frame(width: 56, height: 56)
        .accessibilityHidden(true)
    }
}
