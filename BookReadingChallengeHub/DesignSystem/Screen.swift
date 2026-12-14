import SwiftUI

// Screen scaffold + hero pieces ported from src/components/UI.tsx.

/// Fade + rise entrance (ContentEntrance.tsx). Replays when `replayKey` changes.
private struct ContentEntrance: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let replayKey: String
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 16)
            .onAppear { reveal() }
            .onChange(of: replayKey) { _, _ in
                shown = false
                reveal()
            }
    }

    private func reveal() {
        if reduceMotion {
            shown = true
        } else {
            withAnimation(.easeOut(duration: 0.38)) { shown = true }
        }
    }
}

extension View {
    func contentEntrance(replayKey: String) -> some View {
        modifier(ContentEntrance(replayKey: replayKey))
    }
}

/// Scrollable page container with padding, max width and entrance animation.
struct Screen<Content: View>: View {
    @Environment(\.layout) private var layout
    var transitionKey: String = "screen"
    @ViewBuilder var content: Content

    var body: some View {
        let bottomInset = layout.wide ? layout.padding : FloatingTabBar.contentInset
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: layout.gap) {
                content
            }
            .padding(layout.padding)
            .padding(.bottom, bottomInset)
            .frame(maxWidth: 560, alignment: .leading)
            .frame(maxWidth: .infinity)
            .contentEntrance(replayKey: transitionKey)
        }
        .scrollDismissesKeyboard(.interactively)
    }
}

/// Centered character illustration.
struct Host: View {
    @Environment(\.layout) private var layout
    var pose: Pose = .welcome
    var height: CGFloat = 280
    var body: some View {
        Image(pose.rawValue)
            .resizable()
            .scaledToFit()
            .frame(maxWidth: .infinity)
            .frame(height: min(height, layout.hostHeight))
    }
}

/// Section header: app label + title + subtitle, with a pose on the right.
struct Header: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(\.layout) private var layout
    let title: String
    let subtitle: String
    let pose: Pose

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 7) {
                Text(loc.t("Book Reading Challenge Hub")).folioLabel()
                Text(loc.t(title)).folioTitle(size: layout.titleSize)
                Text(loc.t(subtitle)).folioBody(size: 12)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(pose.rawValue)
                .resizable()
                .scaledToFit()
                .frame(width: layout.compact ? 58 : 76, height: layout.compact ? 118 : 150)
        }
        .frame(minHeight: layout.compact ? 118 : 150)
    }
}

/// Progress ring with centered value and optional caption.
struct Ring: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(\.layout) private var layout
    let progress: Double
    let text: String
    var caption: String?
    var size: CGFloat = 220

    var body: some View {
        let ringSize = min(size, layout.contentWidth - 24, layout.compact ? 190 : size)
        let inset = ringSize * 11 / 200
        let stroke = ringSize * 8 / 200
        let clamped = max(0, min(1, progress))
        ZStack {
            Circle()
                .inset(by: inset)
                .stroke(theme.colors.raised, lineWidth: stroke)
            Circle()
                .inset(by: inset)
                .trim(from: 0, to: clamped)
                .stroke(
                    LinearGradient(colors: [theme.colors.gold, theme.colors.purple],
                                   startPoint: .top, endPoint: .bottom),
                    style: StrokeStyle(lineWidth: stroke, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            VStack(spacing: 5) {
                Text(text)
                    .font(.system(size: ringSize < 100 ? 20 : ringSize < 210 ? 35 : 42, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(theme.colors.text)
                if let caption {
                    Text(caption).font(.system(size: 12)).foregroundStyle(theme.colors.faint)
                }
            }
        }
        .frame(width: ringSize, height: ringSize)
        .frame(maxWidth: .infinity)
    }
}

/// Full-screen completion view (Complete in UI.tsx).
struct CompleteView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    let title: String
    let subtitle: String
    let primary: String
    let backTitle: String
    let onPrimary: () -> Void
    let onBack: () -> Void

    var body: some View {
        Screen {
            Host(pose: .rest, height: 330)
            Text(loc.t(title)).folioTitle().foregroundStyle(theme.colors.gold)
                .frame(maxWidth: .infinity, alignment: .center)
            Text(loc.t(subtitle)).folioBody()
                .frame(maxWidth: .infinity, alignment: .center)
                .multilineTextAlignment(.center)
            FolioButton(title: primary, action: onPrimary)
            FolioButton(title: backTitle, variant: .secondary, action: onBack)
        }
    }
}
