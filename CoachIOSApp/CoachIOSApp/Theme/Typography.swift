import SwiftUI

enum AppFont {
    static let displayLarge = Font.system(size: 34, weight: .bold,  design: .rounded)
    static let titleLarge   = Font.system(size: 22, weight: .semibold, design: .rounded)
    static let titleMedium  = Font.system(size: 18, weight: .semibold, design: .rounded)
    static let label        = Font.system(size: 11, weight: .semibold, design: .rounded)
        .smallCaps()
    static let body         = Font.system(size: 15, weight: .regular, design: .rounded)
    static let bodyStrong   = Font.system(size: 15, weight: .semibold, design: .rounded)
    static let caption      = Font.system(size: 12, weight: .medium,  design: .rounded)
    static let metric       = Font.system(size: 26, weight: .bold,    design: .rounded)
    static let metricSmall  = Font.system(size: 18, weight: .semibold, design: .rounded)
    static let mono         = Font.system(size: 13, design: .monospaced)
}

extension Text {
    func labelStyle() -> some View {
        self.font(AppFont.label)
            .tracking(1.2)
            .foregroundStyle(Palette.textMuted)
    }
}
