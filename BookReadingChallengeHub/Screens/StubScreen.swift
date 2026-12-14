import SwiftUI

/// Temporary placeholder used by the Phase 4 navigation shell. Each real screen
/// replaces its stub in Phase 5.
struct StubScreen: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    let title: String
    let subtitle: String
    let pose: Pose

    var body: some View {
        Screen(transitionKey: title) {
            Header(title: title, subtitle: subtitle, pose: pose)
            VStack(alignment: .leading, spacing: 10) {
                Text(loc.t(title)).folioHeading()
                Text("Native port in progress.").folioBody()
            }
            .folioCard()
        }
    }
}
