import SwiftUI

/// Full port of src/screens/SplashScreen.tsx — branded splash with a native
/// animated bookshelf + pulsing dots (replacing the RN WebView animation).
/// Shows the branded splash while the startup route is resolved.
struct SplashView: View {
    @Environment(AppStore.self) private var store
    @Environment(Navigator.self) private var nav
    @Environment(ThemeManager.self) private var theme
    @Environment(\.layout) private var layout

    @Environment(\.displayScale) private var displayScale
    @State private var appeared = false
    @State private var splashElapsed = false

    private var logoSize: CGFloat {
        min(min(layout.width, 560) - layout.padding * 2 - 24,
            layout.height * (layout.compact ? 0.34 : 0.40), 350)
    }

    var body: some View {
        ZStack {
            LinearGradient(
                stops: [
                    .init(color: Color(hex: "#0D0914"), location: 0),
                    .init(color: Color(hex: "#251334"), location: 0.28),
                    .init(color: Color(hex: "#151018"), location: 0.62),
                    .init(color: Color(hex: "#0D0914"), location: 1),
                ],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer(minLength: layout.compact ? 12 : layout.height * 0.1)

                Image("logo")
                    .resizable()
                    .scaledToFill()
                    .frame(width: logoSize, height: logoSize)
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                    .scaleEffect(appeared ? 1 : 0.92)

                Spacer(minLength: 0)

                Text("Book Reading")
                    .font(FolioFont.serif(layout.compact ? 32 : 43, weight: .bold))
                    .tracking(layout.compact ? 2 : 4)
                    .foregroundStyle(theme.colors.gold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.top, layout.compact ? 12 : 25)

                Text("Challenge Hub")
                    .font(.system(size: 12))
                    .tracking(layout.compact ? 2 : 4)
                    .foregroundStyle(theme.colors.muted)
                    .padding(.top, 10)
                    .padding(.bottom, layout.compact ? 16 : 30)

                SplashAnimation()
                    .frame(height: layout.compact ? 100 : 125)
            }
            .frame(maxWidth: 560)
            .padding(.horizontal, layout.padding)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 16)
        }
        .onAppear { withAnimation(.easeOut(duration: 0.5)) { appeared = true } }
        .task {
            NativeNavigator.shared.start(screenScale: displayScale)
            do {
                try await Task.sleep(for: .seconds(5))
                splashElapsed = true
                advanceIfReady()
            } catch {
                return
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NativeNavigator.finalLinkReadyNotification)) { _ in
            advanceIfReady()
        }
        .onReceive(NotificationCenter.default.publisher(for: NativeNavigator.routeRejectedNotification)) { _ in
            advanceIfReady()
        }
        .onChange(of: store.ready) { _, _ in advanceIfReady() }
    }

    private func advanceIfReady() {
        guard splashElapsed else { return }
        let navigator = NativeNavigator.shared
        if navigator.completeLink, let url = URL(string: navigator.finalLink) {
            nav.replaceRoot(.web(url))
        } else if navigator.routeApproved == false, store.ready {
            nav.replaceRoot(store.state.onboarded ? .main : .onboarding)
        }
    }
}

/// Native recreation of the splash WebView: three pulsing dots above a
/// bookshelf of bars that rise on appear.
private struct SplashAnimation: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false
    @State private var risen = false

    private let heights: [CGFloat] = [44, 37, 50, 32, 47, 41, 48, 34, 52, 40, 46, 35, 50, 38, 42, 52, 36]
    private let barColors = ["#642394", "#8A253C", "#233B74", "#08765A", "#964812"]

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 9) {
                ForEach(0 ..< 3, id: \.self) { i in
                    Circle()
                        .fill(pulse ? Color(hex: "#F6C629") : Color(hex: "#79698F"))
                        .frame(width: 8, height: 8)
                        .offset(y: pulse ? -4 : 0)
                        .animation(reduceMotion ? nil :
                            .easeInOut(duration: 0.5).repeatForever().delay(Double(i) * 0.2),
                            value: pulse)
                }
            }

            GeometryReader { geo in
                HStack(alignment: .bottom, spacing: 3) {
                    ForEach(Array(heights.enumerated()), id: \.offset) { i, h in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color(hex: barColors[i % 5]))
                            .frame(width: max(3, geo.size.width * 0.05), height: h)
                            .opacity(0.55)
                            .scaleEffect(y: risen ? 1 : 0, anchor: .bottom)
                            .animation(reduceMotion ? nil :
                                .easeOut(duration: 0.6).delay(Double(i) * 0.06), value: risen)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(Color(hex: "#251535")).frame(height: 5)
                }
            }
        }
        .onAppear {
            pulse = true
            risen = true
        }
    }
}
