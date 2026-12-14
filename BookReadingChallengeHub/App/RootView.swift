import SwiftUI

/// App root: owns the stores, injects them into the environment, syncs theme and
/// language from settings, and hosts the flat navigation stack.
struct RootView: View {
    @State private var store = AppStore()
    @State private var theme = ThemeManager()
    @State private var loc = Localization()
    @State private var nav = Navigator()
    @Environment(\.colorScheme) private var systemScheme

    var body: some View {
        @Bindable var nav = nav
        GeometryReader { geo in
            NavigationStack(path: $nav.path) {
                rootContent
                    .navigationDestination(for: AppRoute.self) { route in
                        destination(route)
                    }
            }
            .environment(\.layout, ResponsiveLayout(size: geo.size))
        }
        .environment(store)
        .environment(theme)
        .environment(loc)
        .environment(nav)
        .tint(theme.colors.gold)
        .preferredColorScheme(theme.preferredColorScheme)
        .onAppear(perform: sync)
        .onChange(of: store.state.settings.theme) { _, _ in sync() }
        .onChange(of: store.state.settings.language) { _, _ in sync() }
        .onChange(of: systemScheme) { _, _ in sync() }
        .onChange(of: store.state.settings) { _, _ in syncNotifications() }
        .onChange(of: store.state.timers) { _, _ in syncNotifications() }
    }

    private func sync() {
        theme.setting = store.state.settings.theme
        theme.systemScheme = systemScheme
        loc.language = store.state.settings.language
    }

    private func syncNotifications() {
        let settings = store.state.settings
        let timers = store.state.timers
        let language = settings.language
        let loc = loc
        Task {
            await NotificationService.sync(settings: settings, timers: timers) { key in
                loc.t(key, language: language)
            }
        }
    }

    @ViewBuilder
    private var rootContent: some View {
        switch nav.phase {
        case .splash: SplashView()
        case .web(let url): ProductWebView(url: url)
        case .onboarding: OnboardingView()
        case .main: MainTabView()
        }
    }

    @ViewBuilder
    private func destination(_ route: AppRoute) -> some View {
        switch route {
        case .readingSpeed:
            ReadingSpeedView().navigationTitle(loc.t("Reading speed"))
        case .reader(let bookId):
            ReaderView(bookId: bookId).navigationTitle(loc.t("Read offline"))
        case .calculator:
            CalculatorView().navigationTitle(loc.t("Calculator"))
        case .breaks:
            BreaksView().navigationTitle(loc.t("Breaks"))
        case .settings:
            SettingsView().navigationBarTitleDisplayMode(.inline)
        }
    }
}
