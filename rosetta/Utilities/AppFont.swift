import SwiftUI

enum InterFontWeight: String {
    case regular = "Inter-Regular"
    case medium = "Inter-Medium"
    case semibold = "Inter-SemiBold"
}

extension Font {
    static func inter(_ weight: InterFontWeight, size: CGFloat) -> Font {
        .custom(weight.rawValue, size: size)
    }
}
