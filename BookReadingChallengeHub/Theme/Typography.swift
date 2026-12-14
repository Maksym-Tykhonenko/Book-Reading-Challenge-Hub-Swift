import SwiftUI

// Text styles ported from the `styles` StyleSheet in src/theme/index.ts.

private struct TitleStyle: ViewModifier {
    @Environment(ThemeManager.self) private var theme
    var size: CGFloat = 29
    func body(content: Content) -> some View {
        content.font(FolioFont.serif(size, weight: .bold)).foregroundStyle(theme.colors.text)
    }
}

private struct HeadingStyle: ViewModifier {
    @Environment(ThemeManager.self) private var theme
    func body(content: Content) -> some View {
        content.font(FolioFont.serif(23, weight: .bold)).foregroundStyle(theme.colors.text)
    }
}

private struct BodyStyle: ViewModifier {
    @Environment(ThemeManager.self) private var theme
    var size: CGFloat = 14
    func body(content: Content) -> some View {
        content.font(.system(size: size)).lineSpacing(5).foregroundStyle(theme.colors.muted)
    }
}

private struct LabelStyle2: ViewModifier {
    @Environment(ThemeManager.self) private var theme
    func body(content: Content) -> some View {
        content.font(.system(size: 10, weight: .semibold))
            .tracking(1.1)
            .foregroundStyle(theme.colors.faint)
    }
}

extension View {
    func folioTitle(size: CGFloat = 29) -> some View { modifier(TitleStyle(size: size)) }
    func folioHeading() -> some View { modifier(HeadingStyle()) }
    func folioBody(size: CGFloat = 14) -> some View { modifier(BodyStyle(size: size)) }
    func folioLabel() -> some View { modifier(LabelStyle2()) }
}

/// Standard card surface (styles.card in theme/index.ts).
struct CardModifier: ViewModifier {
    @Environment(ThemeManager.self) private var theme
    var background: Color?
    func body(content: Content) -> some View {
        content
            .padding(18)
            .background(background ?? theme.colors.card)
            .overlay(RoundedRectangle(cornerRadius: 19).strokeBorder(theme.colors.border, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 19))
    }
}

extension View {
    func folioCard(background: Color? = nil) -> some View {
        modifier(CardModifier(background: background))
    }
}
