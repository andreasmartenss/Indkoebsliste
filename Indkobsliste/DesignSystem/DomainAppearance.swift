import ShoppingDomain
import SwiftUI

// How domain types look. Their Danish names are in ShoppingFeatures/Formatting.

extension Department {
    var symbolName: String {
        switch self {
        case .produce: "carrot.fill"
        case .dairy: "waterbottle.fill"
        case .bakery: "birthday.cake.fill"
        case .pantry: "shippingbox.fill"
        case .frozen: "snowflake"
        case .household: "bubbles.and.sparkles.fill"
        }
    }

    /// Dark enough for a white icon on top.
    var fillColor: Color {
        switch self {
        case .produce: Color(hex: 0x23863F)
        case .dairy: Color(hex: 0x2372D2)
        case .bakery: Color(hex: 0xB85F0B)
        case .pantry: Color(hex: 0x7C4DC4)
        case .frozen: Color(hex: 0x14808C)
        case .household: Color(hex: 0xC93A4B)
        }
    }

    /// For an icon directly on a card, so it is brighter in dark mode.
    var iconColor: Color {
        switch self {
        case .produce: Color(light: 0x23863F, dark: 0x4CD07D)
        case .dairy: Color(light: 0x2372D2, dark: 0x6AA9FF)
        case .bakery: Color(light: 0xB85F0B, dark: 0xFF9F45)
        case .pantry: Color(light: 0x7C4DC4, dark: 0xB893F5)
        case .frozen: Color(light: 0x14808C, dark: 0x4CC5D2)
        case .household: Color(light: 0xC93A4B, dark: 0xFF7A88)
        }
    }
}

extension ListSymbol {
    var symbolName: String {
        switch self {
        case .basket: "basket.fill"
        case .party: "party.popper.fill"
        case .tools: "hammer.fill"
        case .pharmacy: "cross.fill"
        case .gift: "gift.fill"
        case .home: "house.fill"
        }
    }

    var fillColor: Color {
        switch self {
        case .basket: .brand
        case .party: Color(hex: 0x7C4DC4)
        case .tools: Color(hex: 0xB85F0B)
        case .pharmacy: Color(hex: 0xC93A4B)
        case .gift: Color(hex: 0x2372D2)
        case .home: Color(hex: 0x14808C)
        }
    }
}
