import SwiftUI

/// Floating pill tab bar (bottom) / side rail (wide), ported from the custom
/// tabBarStyle in src/navigation/AppNavigator.tsx.
struct FloatingTabBarView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Binding var selection: MainTab
    var vertical = false

    private func item(_ tab: MainTab) -> some View {
        let active = selection == tab
        return Button {
            selection = tab
        } label: {
            VStack(spacing: 3) {
                TabIcon(name: tab.rawValue, color: active ? theme.colors.gold : theme.colors.faint)
                Text(loc.t(tab.label))
                    .font(.system(size: 9))
                    .foregroundStyle(active ? theme.colors.gold : theme.colors.faint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: vertical ? 56 : nil)
            .padding(.vertical, vertical ? 2 : 0)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    var body: some View {
        Group {
            if vertical {
                VStack(spacing: 2) { ForEach(MainTab.allCases) { item($0) } }
                    .padding(.vertical, 9)
                    .padding(.horizontal, 4)
                    .frame(width: 96)
            } else {
                HStack(spacing: 0) { ForEach(MainTab.allCases) { item($0) } }
                    .padding(.horizontal, 4)
                    .padding(.top, 9)
                    .padding(.bottom, 7)
                    .frame(height: FloatingTabBar.height)
            }
        }
        .background(theme.colors.card)
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(theme.colors.border, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: .black.opacity(0.3), radius: 14, x: 0, y: 7)
    }
}
