import SwiftUI
import UIKit

// Colours that aren't here come from the system (`.secondary`, grouped backgrounds)
// and follow light and dark mode by themselves.

extension Color {
    /// Buttons and the highlighted list. White text on it is readable in both modes.
    static let brand = Color(hex: 0x1E7E37)

    /// Ticks and progress. Brighter in dark mode, so it stands out on black.
    static let progress = Color(light: 0x1E7E37, dark: 0x4CD07D)

    /// The tick mark drawn on top of `progress`.
    static let onProgress = Color(light: 0xFFFFFF, dark: 0x04240F)

    static let screenBackground = Color(uiColor: .systemGroupedBackground)
    static let card = Color(uiColor: .secondarySystemGroupedBackground)
    static let track = Color(uiColor: .systemFill)

    init(hex: UInt32) {
        self.init(uiColor: UIColor(hex: hex))
    }

    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    fileprivate convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

enum Metrics {
    static let cardRadius: CGFloat = 24
    /// Apple's smallest recommended size for something you tap.
    static let minimumTapSize: CGFloat = 44
}
