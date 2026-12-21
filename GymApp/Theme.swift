import SwiftUI
import UIKit

enum Theme: String, CaseIterable {
    case plum, green, brass, rose, teal

    private var pair: (Int, Int) {
        switch self {
        case .plum: (0x6B3D7A, 0xC39BD3)
        case .green: (0x2F6B4F, 0x8FD0AC)
        case .brass: (0x80602A, 0xE3C27E)
        case .rose: (0x9C4A61, 0xE39AAA)
        case .teal: (0x2A6A70, 0x8CCDD2)
        }
    }
    var color: Color {
        let (light, dark) = pair
        return Self.adaptive(light, dark)
    }

    @MainActor static func configureBars() {
        func title(_ weight: String, _ size: CGFloat, _ style: UIFont.TextStyle) -> [NSAttributedString.Key: Any] {
            guard let font = UIFont(name: "Montserrat-" + weight, size: size) else { return [:] }
            return [.font: UIFontMetrics(forTextStyle: style).scaledFont(for: font)]
        }
        UINavigationBar.appearance().titleTextAttributes = title("SemiBold", 17, .headline)
        UINavigationBar.appearance().largeTitleTextAttributes = title("Bold", 34, .largeTitle)
        for state: UIControl.State in [.normal, .selected] {
            UITabBarItem.appearance().setTitleTextAttributes(title("Medium", 10, .caption2), for: state)
        }
    }
}

extension Lifter {
    var accent: Color {
        let fallback: Theme = name.caseInsensitiveCompare("Ben") == .orderedSame ? .green : .plum
        return (theme.flatMap(Theme.init(rawValue:)) ?? fallback).color
    }
}

extension Font {
    static func app(_ style: TextStyle = .body) -> Font {
        let face: String
        let size: CGFloat
        switch style {
        case .largeTitle: (face, size) = ("Bold", 34)
        case .title: (face, size) = ("Bold", 28)
        case .title2: (face, size) = ("Bold", 22)
        case .title3: (face, size) = ("SemiBold", 20)
        case .headline: (face, size) = ("SemiBold", 17)
        case .subheadline: (face, size) = ("Medium", 15)
        case .footnote: (face, size) = ("Regular", 13)
        case .caption: (face, size) = ("Medium", 12)
        default: (face, size) = ("Regular", 17)
        }
        return .custom("Montserrat-" + face, size: size, relativeTo: style)
    }
}

extension Theme {
    static let onTarget = adaptive(0x247337, 0x77DA89)
    static let caution = adaptive(0x836000, 0xFFDB58)
    static let outside = adaptive(0xBB252D, 0xFF8686)

    private static func adaptive(_ light: Int, _ dark: Int) -> Color {
        Color(uiColor: UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat(rgb >> 16) / 255, green: CGFloat(rgb >> 8 & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
        })
    }
}

enum CastlePalette {
    static let night = Color(hex: 0x151220)
    static let dusk = Color(hex: 0x49275E)
    static let hills = Color(hex: 0x342344)
    static let panel = Color(hex: 0x211B2E)
    static let cream = Color(hex: 0xF2EBD9)
    static let gold = Color(hex: 0xCEA556)
    static let shine = Color(hex: 0xFFF2A4)
    static let stone = Color(hex: 0x716486)
    static let path = Color(hex: 0x887598)
    static let base = Color(hex: 0x414C68)
    static let plum = Color(hex: 0xA357AD)
    static let jade = Color(hex: 0x528F86)
    static let sunset = Color(hex: 0xEB7652)
    static let zones = [plum, jade, gold]
}

private extension Color {
    init(hex: Int) {
        self.init(red: Double(hex >> 16) / 255, green: Double(hex >> 8 & 255) / 255,
                  blue: Double(hex & 255) / 255)
    }
}
