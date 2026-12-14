import Foundation

/// Detail destinations pushed on the root stack (flat navigation), mirroring the
/// root Stack.Navigator screens in src/navigation/AppNavigator.tsx.
enum AppRoute: Hashable {
    case readingSpeed
    case reader(bookId: String)
    case calculator
    case breaks
    case settings
}

/// Top-level phase shown at the root of the stack.
enum AppPhase {
    case splash
    case web(URL)
    case onboarding
    case main
}

/// Bottom tabs (order matches the Tab.Navigator in AppNavigator.tsx).
enum MainTab: String, CaseIterable, Identifiable {
    case books = "Books"
    case challenges = "Challenges"
    case sessions = "Sessions"
    case discover = "Discover"
    case progress = "Progress"

    var id: String { rawValue }

    /// Tab bar label (Books is shown as "My Books").
    var label: String { self == .books ? "My Books" : rawValue }
}
