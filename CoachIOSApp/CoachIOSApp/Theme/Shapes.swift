import SwiftUI

enum Shapes {
    static let cardRadius: CGFloat = 22
    static let pillRadius: CGFloat = 18
    static let chipRadius: CGFloat = 12
    static let buttonRadius: CGFloat = 16

    static var card: RoundedRectangle { RoundedRectangle(cornerRadius: cardRadius,
                                                          style: .continuous) }
    static var pill: RoundedRectangle { RoundedRectangle(cornerRadius: pillRadius,
                                                          style: .continuous) }
    static var chip: RoundedRectangle { RoundedRectangle(cornerRadius: chipRadius,
                                                          style: .continuous) }
    static var button: RoundedRectangle { RoundedRectangle(cornerRadius: buttonRadius,
                                                            style: .continuous) }
}
