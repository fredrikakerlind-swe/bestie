import SwiftUI
import UIKit

/// Appens färger. Alla har en ljus och en mörk variant.
enum Theme {
    static let background = Color(light: 0xFFF6F3, dark: 0x17121A)
    static let card = Color(light: 0xFFFFFF, dark: 0x251E29)
    static let accent = Color(light: 0xE85D82, dark: 0xFF8AA6)
    static let lavender = Color(light: 0xEDE6FB, dark: 0x302744)
    static let peach = Color(light: 0xFFE8DC, dark: 0x3A2A24)
    static let mint = Color(light: 0xE2F5EC, dark: 0x1F3329)

    static let redFlag = Color(light: 0xE5576B, dark: 0xFF6F82)
    static let greenFlag = Color(light: 0x3FA77A, dark: 0x5CCB98)

    /// Lugn ton för allvarliga ämnen.
    static let calm = Color(light: 0xE7F1F6, dark: 0x1C2A31)
    static let calmInk = Color(light: 0x2F5D73, dark: 0x9CCBE0)

    static let cornerRadius: CGFloat = 24
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

/// Rundat kort med mjuk skugga.
struct CardModifier: ViewModifier {
    var color: Color = Theme.card

    func body(content: Content) -> some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(color, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
    }
}

extension View {
    func card(_ color: Color = Theme.card) -> some View {
        modifier(CardModifier(color: color))
    }
}
