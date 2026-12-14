import SwiftUI

// Ported from src/theme/index.ts (colors + lightColors).
struct Palette {
    let background: Color
    let card: Color
    let raised: Color
    let border: Color
    let text: Color
    let muted: Color
    let faint: Color
    let gold: Color
    let orange: Color
    let purple: Color
    let green: Color

    static let dark = Palette(
        background: Color(hex: "#0D0914"),
        card: Color(hex: "#1B1329"),
        raised: Color(hex: "#2C1C40"),
        border: Color(hex: "#332344"),
        text: Color(hex: "#F4EDFF"),
        muted: Color(hex: "#B4A4CD"),
        faint: Color(hex: "#B0A0C4"),
        gold: Color(hex: "#F6C629"),
        orange: Color(hex: "#DE8500"),
        purple: Color(hex: "#8B32F0"),
        green: Color(hex: "#008866")
    )

    static let light = Palette(
        background: Color(hex: "#FAF7F0"),
        card: Color(hex: "#FFFFFF"),
        raised: Color(hex: "#EEE5F5"),
        border: Color(hex: "#CFC4DA"),
        text: Color(hex: "#251833"),
        muted: Color(hex: "#51435E"),
        faint: Color(hex: "#65536F"),
        gold: Color(hex: "#805200"),
        orange: Color(hex: "#DE8500"),
        purple: Color(hex: "#7223AF"),
        green: Color(hex: "#008866")
    )
}

enum FloatingTabBar {
    static let bottom: CGFloat = 20
    static let height: CGFloat = 68
    static let horizontalInset: CGFloat = 16
    static let contentInset: CGFloat = 108
}

/// Character illustration poses (src/assets/index.ts). rawValue == asset name.
enum Pose: String {
    case welcome
    case challenge
    case reading
    case calculator
    case rest
}

enum FolioFont {
    /// Platform serif used throughout (Georgia on iOS).
    static func serif(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .custom("Georgia", size: size).weight(weight)
    }
}
