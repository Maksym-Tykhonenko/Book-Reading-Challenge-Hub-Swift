import SwiftUI

// Reusable primitives ported from src/components/UI.tsx.

enum ButtonVariant { case primary, secondary, subtle }

/// Dims while pressed, matching the RN Pressable opacity behaviour.
struct PressableOpacity: ButtonStyle {
    var disabled = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(disabled ? 0.45 : configuration.isPressed ? 0.78 : 1)
    }
}

struct FolioButton: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc

    let title: String
    var variant: ButtonVariant = .primary
    var disabled = false
    let action: () -> Void

    private var gradientColors: [Color] {
        switch variant {
        case .primary: return [Color(hex: "#F7CC2A"), Color(hex: "#DF8500")]
        case .secondary: return [Color(hex: "#231335"), Color(hex: "#1A102A")]
        case .subtle: return [Color(hex: "#262014"), Color(hex: "#221C18")]
        }
    }
    private var borderColor: Color {
        switch variant {
        case .primary: return .clear
        case .secondary: return Color(hex: "#51247B")
        case .subtle: return Color(hex: "#66501C")
        }
    }
    private var textColor: Color {
        switch variant {
        case .primary: return Color(hex: "#170E04")
        case .secondary: return Color(hex: "#D2B4ED")
        case .subtle: return Color(hex: "#F6C629")
        }
    }

    var body: some View {
        Button(action: action) {
            Text(loc.t(title))
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(textColor)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 54)
                .padding(15)
                .background(
                    LinearGradient(colors: gradientColors, startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(borderColor, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 15))
                .shadow(color: variant == .primary ? theme.colors.gold.opacity(0.2) : .clear,
                        radius: 13, x: 0, y: 4)
        }
        .buttonStyle(PressableOpacity(disabled: disabled))
        .disabled(disabled)
    }
}

struct BackButton: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    var title = "Back"
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text("‹ \(loc.t(title))")
                .font(.system(size: 13))
                .foregroundStyle(theme.colors.gold)
                .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct Chip: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    let title: String
    var selected = false
    var action: (() -> Void)?

    var body: some View {
        let label = Text(loc.t(title))
            .font(.system(size: 12, weight: selected ? .bold : .regular))
            .foregroundStyle(selected ? (theme.dark ? Color(hex: "#211609") : .white) : theme.colors.muted)
            .padding(.horizontal, 13)
            .padding(.vertical, 9)
            .frame(minHeight: 40)
            .background(selected ? theme.colors.gold : theme.colors.card)
            .overlay(RoundedRectangle(cornerRadius: 18)
                .strokeBorder(selected ? theme.colors.gold : theme.colors.border, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 18))
        if let action {
            Button(action: action) { label }.buttonStyle(PressableOpacity())
        } else {
            label
        }
    }
}

struct Tile: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    let title: String
    let subtitle: String
    let icon: String
    var detail: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(icon)
                    .font(.system(size: 22))
                    .frame(width: 43, height: 43)
                    .background(Color(hex: "#3B2850"))
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 4) {
                    Text(loc.t(title)).font(.system(size: 15, weight: .bold)).foregroundStyle(theme.colors.text)
                    Text(loc.t(subtitle)).font(.system(size: 12)).lineSpacing(3).foregroundStyle(theme.colors.faint)
                    if let detail {
                        Text(loc.t(detail)).font(.system(size: 11)).foregroundStyle(theme.colors.purple)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text("›").foregroundStyle(theme.colors.faint)
            }
            .folioCard(background: theme.colors.raised)
        }
        .buttonStyle(PressableOpacity())
    }
}

struct Dots: View {
    @Environment(ThemeManager.self) private var theme
    let count: Int
    let index: Int
    var body: some View {
        HStack(spacing: 6) {
            ForEach(0 ..< max(0, count), id: \.self) { i in
                RoundedRectangle(cornerRadius: 4)
                    .fill(i == index ? theme.colors.gold : Color(hex: "#3D3445"))
                    .frame(width: i == index ? 22 : 6, height: 6)
            }
        }
        .padding(6)
        .frame(maxWidth: .infinity)
    }
}

struct Bookshelf: View {
    @Environment(ThemeManager.self) private var theme
    private let heights: [CGFloat] = [44, 37, 52, 31, 49, 43, 58, 36, 49, 54, 40, 57, 33, 49, 45]
    private let colors = ["#5E2288", "#752035", "#213760", "#076550", "#824111"]
    var body: some View {
        HStack(alignment: .bottom, spacing: 4) {
            ForEach(Array(heights.enumerated()), id: \.offset) { i, h in
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color(hex: colors[i % 5]))
                    .frame(maxWidth: 14)
                    .frame(height: h)
            }
        }
        .frame(height: 65)
        .frame(maxWidth: .infinity)
        .overlay(alignment: .bottom) {
            Rectangle().fill(theme.colors.raised).frame(height: 5)
        }
    }
}

/// Horizontal scroll of chips / categories (CategoryRow in UI.tsx).
struct CategoryRow<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) { content }.padding(.vertical, 2)
        }
    }
}
