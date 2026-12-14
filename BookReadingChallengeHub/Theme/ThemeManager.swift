import SwiftUI
import Observation

/// Resolves the active palette from the user's theme setting and the system
/// appearance. Mirrors src/theme/ThemeProvider.tsx.
@MainActor
@Observable
final class ThemeManager {
    var setting: AppTheme = .dark
    var systemScheme: ColorScheme = .dark

    /// `dark` when theme == dark, or theme == system and the system isn't light.
    var dark: Bool {
        setting == .dark || (setting == .system && systemScheme != .light)
    }

    var colors: Palette { dark ? .dark : .light }

    /// Preferred color scheme to force on the SwiftUI hierarchy (nil = follow system).
    var preferredColorScheme: ColorScheme? {
        switch setting {
        case .dark: return .dark
        case .light: return .light
        case .system: return nil
        }
    }
}
