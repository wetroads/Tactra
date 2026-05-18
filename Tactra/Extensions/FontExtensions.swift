import SwiftUI

extension Font {
    static func avenir(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        switch weight {
        case .bold, .heavy, .black, .semibold:
            return .custom("Avenir-Light", size: size)
        case .medium:
            return .custom("Avenir-Medium", size: size)
        default:
            return .custom("Avenir-Book", size: size)
        }
    }

    static let avenirLargeTitle = Font.custom("Avenir-Light", size: 34)
    static let avenirTitle = Font.custom("Avenir-Light", size: 28)
    static let avenirTitle2 = Font.custom("Avenir-Light", size: 22)
    static let avenirTitle3 = Font.custom("Avenir-Medium", size: 20)
    static let avenirHeadline = Font.custom("Avenir-Light", size: 17)
    static let avenirBody = Font.custom("Avenir-Book", size: 17)
    static let avenirCallout = Font.custom("Avenir-Book", size: 16)
    static let avenirSubheadline = Font.custom("Avenir-Book", size: 15)
    static let avenirFootnote = Font.custom("Avenir-Book", size: 13)
    static let avenirCaption = Font.custom("Avenir-Book", size: 12)
    static let avenirCaption2 = Font.custom("Avenir-Book", size: 11)
}
