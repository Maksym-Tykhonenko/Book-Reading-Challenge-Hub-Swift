import SwiftUI

/// Full port of src/screens/OnboardingScreen.tsx — 5-slide intro deck with
/// Skip / Continue / Start Reading and a page-dots indicator.
struct OnboardingView: View {
    @Environment(AppStore.self) private var store
    @Environment(Navigator.self) private var nav
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(\.layout) private var layout

    private struct Slide {
        let title: String
        let quote: String
        let description: String
        let pose: Pose
        let accent: String
    }

    private let slides: [Slide] = [
        Slide(title: "Reading Challenges",
              quote: "“I’ll give you fresh reading challenges whenever you want something new to try.”",
              description: "Get instant challenges — no manual goal-setting needed. Spin the wheel, pick a pack, or generate a random challenge in one tap.",
              pose: .welcome, accent: "#DDB728"),
        Slide(title: "Focused Reading",
              quote: "“Choose a session, put distractions aside, and focus on your book.”",
              description: "Pick a 10, 20, 30, or 60-minute session. A clean countdown timer keeps you focused — no setup, just start reading.",
              pose: .challenge, accent: "#A54AEC"),
        Slide(title: "Discover Something New",
              quote: "“Not sure what to read next? I’ll help you discover a new direction.”",
              description: "Spin the genre wheel and randomly generate your next book’s length, era, mood, and setting. Instant inspiration.",
              pose: .reading, accent: "#9C49E1"),
        Slide(title: "Plan Your Finish",
              quote: "“Tell me where you are in your book, and I’ll calculate a comfortable plan to finish it.”",
              description: "Enter your total and current page. Book Reading Challenge Hub calculates your daily reading target and builds a complete finish plan automatically.",
              pose: .calculator, accent: "#D69814"),
        Slide(title: "Take Better Breaks",
              quote: "“When it’s time for a pause, I’ll guide you through a short reading break.”",
              description: "Guided eye breaks, posture resets, and relaxation sequences. Short, purposeful pauses that get you back to your book refreshed.",
              pose: .rest, accent: "#078569"),
    ]

    @State private var index = 0

    private var slide: Slide { slides[index] }
    private var isLast: Bool { index == slides.count - 1 }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: layout.compact ? 8 : 16) {
                    HStack {
                        Spacer()
                        if index < slides.count - 1 {
                            Button(action: finish) {
                                Text(loc.t("Skip"))
                                    .font(.system(size: 15))
                                    .foregroundStyle(theme.colors.faint)
                                    .padding(8)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(minHeight: 36)

                    Host(pose: slide.pose, height: layout.hostHeight)
                        .frame(maxWidth: .infinity)

                    VStack(spacing: layout.compact ? 9 : 13) {
                        Text(loc.t(slide.title))
                            .font(FolioFont.serif(layout.compact ? 24 : 27, weight: .bold))
                            .foregroundStyle(theme.colors.text)
                            .multilineTextAlignment(.center)

                        Text(loc.t(slide.quote))
                            .font(FolioFont.serif(layout.compact ? 14 : 16).italic())
                            .foregroundStyle(Color(hex: slide.accent))
                            .lineSpacing(layout.compact ? 7 : 7)
                            .multilineTextAlignment(.center)

                        Text(loc.t(slide.description))
                            .folioBody()
                            .lineSpacing(9)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.vertical, layout.compact ? 4 : 12)
                }
                .padding(layout.padding)
                .padding(.top, 5)
                .frame(maxWidth: 560, alignment: .center)
                .frame(maxWidth: .infinity)
                .contentEntrance(replayKey: "slide-\(index)")
            }

            VStack(spacing: 8) {
                Dots(count: slides.count, index: index)
                FolioButton(title: isLast ? "Start Reading" : "Continue") {
                    if isLast { finish() } else {
                        withAnimation(.easeInOut(duration: 0.25)) { index += 1 }
                    }
                }
            }
            .padding(.horizontal, layout.padding)
            .padding(.top, 8)
            .padding(.bottom, layout.compact ? 10 : 16)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
    }

    private func finish() {
        store.update { var s = $0; s.onboarded = true; return s }
        nav.replaceRoot(.main)
    }
}
