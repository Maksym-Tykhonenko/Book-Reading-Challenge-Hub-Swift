import SwiftUI
import Observation

/// Flat-navigation controller: a replaceable root phase plus a push/pop stack of
/// detail routes, shared through the environment.
@MainActor
@Observable
final class Navigator {
    var phase: AppPhase = .splash
    var path: [AppRoute] = []
    var tab: MainTab = .books

    func push(_ route: AppRoute) { path.append(route) }

    func pop() { if !path.isEmpty { path.removeLast() } }

    func popToRoot() { path.removeAll() }

    /// Replace the root phase (like navigation.replace in the RN flat stack).
    func replaceRoot(_ phase: AppPhase) {
        path.removeAll()
        self.phase = phase
    }

    func select(_ tab: MainTab) { self.tab = tab }
}
