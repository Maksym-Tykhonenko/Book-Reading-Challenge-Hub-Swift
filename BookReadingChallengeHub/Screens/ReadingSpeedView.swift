import SwiftUI

/// Full port of src/screens/ReadingSpeedScreen.tsx — accelerating word-flash speed test.
struct ReadingSpeedView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(\.scenePhase) private var scenePhase

    private enum Phase { case ready, running, paused, result }

    @State private var book: OfflineBook = OfflineLibrary.books.randomElement() ?? OfflineLibrary.books.first!
    @State private var phase: Phase = .ready
    @State private var index = 0
    @State private var elapsed: Double = 0
    @State private var countdown = 3

    @State private var words: [String] = []
    @State private var position = 0
    @State private var accumulated: Double = 0
    @State private var began: Date?
    @State private var runner: Task<Void, Never>?

    var body: some View {
        Screen {
            Text(loc.t("Reading speed")).folioTitle(size: 25)
            Text(loc.t("One word at a time. Start at 120 words/min; every 10 seconds the pace increases by 20. Press Stop when you can no longer keep up."))
                .folioBody()
            Text("\(book.title) · \(book.author) · English").folioLabel()
            Text(loc.t("Random English excerpts from the offline library. This estimates visual reading pace, not comprehension or everyday reading speed."))
                .folioBody()

            switch phase {
            case .ready: readyButtons
            case .running, .paused: testView
            case .result: resultCard
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase != .active && phase == .running { pauseTest() }
        }
        .onDisappear { runner?.cancel() }
    }

    @ViewBuilder private var readyButtons: some View {
        FolioButton(title: "Start speed test") { start() }
        FolioButton(title: "Another random text", variant: .secondary) { pickAnother() }
    }

    @ViewBuilder private var testView: some View {
        VStack {
            Text(phase == .paused ? loc.t("Paused")
                 : countdown > 0 ? "\(countdown)"
                 : (words.indices.contains(index) ? words[index] : ""))
                .font(.system(size: 36, weight: .semibold))
                .foregroundStyle(theme.colors.text)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 200)
        .folioCard()

        FlowRow {
            Chip(title: "\(speedAt(elapsed)) \(loc.t("words/min"))")
            Chip(title: "\(Int(elapsed / 1000)) \(loc.t("seconds"))")
        }

        if phase == .paused {
            FolioButton(title: "Resume test") { phase = .running; runClock() }
            FolioButton(title: "Finish test", variant: .secondary) { finishToResult() }
        } else {
            FolioButton(title: "Stop") { stopClock(); phase = .result }
        }
    }

    private var resultCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(loc.t("Your approximate pace")).folioHeading()
            Text(elapsed >= 10_000 ? "≈ \(estimatedSpeed(elapsed)) \(loc.t("words/min"))"
                 : loc.t("Not enough time to estimate"))
                .folioTitle(size: 25)
            Text(loc.t("The result uses the last fully completed 10-second level, before the pace became too fast. Try at least 10 seconds."))
                .folioBody()
            Text("\(loc.t("Stop pace")): \(speedAt(elapsed)) \(loc.t("words/min")) · \(position) \(loc.t("words shown"))")
                .folioLabel()
            FolioButton(title: "Try another text") { pickAnother(); phase = .ready }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    // MARK: - Logic

    private func pickAnother() {
        let choices = OfflineLibrary.books.filter { $0.id != book.id }
        if let next = choices.randomElement() { book = next }
    }

    private func start() {
        words = book.paragraphs.joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(whereSeparator: \.isWhitespace).map(String.init)
        position = 0
        accumulated = 0
        began = nil
        index = 0
        elapsed = 0
        countdown = 3
        phase = .running
        runClock()
    }

    private func runClock() {
        runner?.cancel()
        runner = Task { @MainActor in
            var remaining = 3
            countdown = remaining
            while remaining > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
                remaining -= 1
                countdown = remaining
            }
            began = Date()
            while position < words.count {
                let ms = accumulated + Date().timeIntervalSince(began ?? Date()) * 1000
                elapsed = ms
                index = position
                position += 1
                let interval = 60_000 / Double(speedAt(ms))
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000))
                if Task.isCancelled { return }
            }
            accumulated = elapsed
            began = nil
            phase = .result
        }
    }

    private func stopClock() {
        runner?.cancel()
        if let start = began {
            accumulated += Date().timeIntervalSince(start) * 1000
            began = nil
        }
        elapsed = accumulated
    }

    private func pauseTest() {
        stopClock()
        phase = .paused
    }

    private func finishToResult() {
        runner?.cancel()
        phase = .result
    }
}
