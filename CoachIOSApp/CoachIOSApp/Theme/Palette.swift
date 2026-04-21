import SwiftUI

/// Matches `ui/theme/Color.kt` in the Android app (IMUCoachTheme dark palette).
enum Palette {
    // Base surfaces
    static let navy         = Color(red: 0x07/255, green: 0x11/255, blue: 0x1A/255)
    static let panelDark    = Color(red: 0x0D/255, green: 0x18/255, blue: 0x28/255)
    static let panelStrong  = Color(red: 0x16/255, green: 0x22/255, blue: 0x36/255)
    static let surfaceDim   = Color(red: 0x1A/255, green: 0x2A/255, blue: 0x3F/255)

    // Hairlines
    static let lineFaint    = Color(red: 0xA0/255, green: 0xC4/255,
                                    blue: 0xFF/255, opacity: 0.10)
    static let lineStrong   = Color(red: 0xA0/255, green: 0xC4/255,
                                    blue: 0xFF/255, opacity: 0.18)

    // Text
    static let textPrimary  = Color(red: 0xED/255, green: 0xF4/255, blue: 0xFF/255)
    static let textSoft     = Color(red: 0xCA/255, green: 0xD8/255, blue: 0xEC/255)
    static let textMuted    = Color(red: 0x97/255, green: 0xAC/255, blue: 0xC8/255)

    // Accents
    static let teal         = Color(red: 0x58/255, green: 0xD9/255, blue: 0xC7/255)
    static let tealMint     = Color(red: 0x8C/255, green: 0xF0/255, blue: 0xDF/255)
    static let gold         = Color(red: 0xFF/255, green: 0xC9/255, blue: 0x6B/255)
    static let coral        = Color(red: 0xFF/255, green: 0x81/255, blue: 0x68/255)
    static let blue         = Color(red: 0x79/255, green: 0xA7/255, blue: 0xFF/255)
    static let purple       = Color(red: 0xA7/255, green: 0x8B/255, blue: 0xFA/255)

    // Gradients reused across screens
    static let backgroundGradient = LinearGradient(
        colors: [navy, panelDark, navy],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let glassGradient = LinearGradient(
        colors: [
            panelStrong.opacity(0.85),
            panelDark.opacity(0.75),
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let tealGradient = LinearGradient(
        colors: [teal, tealMint],
        startPoint: .leading, endPoint: .trailing
    )

    static func zoneColor(_ zone: Int) -> Color {
        switch zone {
        case 0: return textMuted
        case 1: return blue
        case 2: return teal
        case 3: return gold
        case 4: return coral
        default: return purple
        }
    }
}
