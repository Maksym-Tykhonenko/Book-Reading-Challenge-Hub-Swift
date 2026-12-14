import SwiftUI

/// Main tabs with the floating pill bar (bottom) or side rail (wide).
struct MainTabView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Navigator.self) private var nav
    @Environment(\.layout) private var layout

    var body: some View {
        @Bindable var nav = nav
        ZStack(alignment: layout.wide ? .bottomLeading : .bottom) {
            theme.colors.background.ignoresSafeArea()

            if layout.wide {
                HStack(spacing: 0) {
                    FloatingTabBarView(selection: $nav.tab, vertical: true)
                        .padding(.leading, 12)
                        .padding(.vertical, 12)
                    screen(nav.tab)
                }
            } else {
                screen(nav.tab)
                FloatingTabBarView(selection: $nav.tab)
                    .padding(.horizontal, FloatingTabBar.horizontalInset)
                    .padding(.bottom, FloatingTabBar.bottom)
            }
        }
    }

    @ViewBuilder
    private func screen(_ tab: MainTab) -> some View {
        switch tab {
        case .books: BooksView()
        case .challenges: ChallengesView()
        case .sessions: SessionsView()
        case .discover: DiscoverView()
        case .progress: ProgressDashboardView()
        }
    }
}
