import SwiftUI

/// Full port of src/screens/SessionsScreen.tsx — reading timer with breaks + Pomodoro.
struct SessionsView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(AppStore.self) private var store
    @Environment(\.layout) private var layout

    private enum SView { case home, ready, timer, complete }

    private struct SessionMode: Identifiable {
        let minutes: Int
        let title: String
        let description: String
        let color: String
        var id: Int { minutes }
    }

    private static let modes = [
        SessionMode(minutes: 10, title: "Quick Read",
                    description: "A short burst of focused reading", color: "#00795F"),
        SessionMode(minutes: 20, title: "Short Session",
                    description: "Standard short reading session", color: "#294D89"),
        SessionMode(minutes: 30, title: "Focus Reading",
                    description: "Uninterrupted focused reading", color: "#852AB3"),
        SessionMode(minutes: 60, title: "Deep Reading",
                    description: "Long session with an optional break", color: "#9D173D"),
    ]

    @State private var view: SView = .home
    @State private var minutes = 10
    @State private var completedSeconds: Double = 0
    @State private var completedId: String?
    @State private var customMinutes = "25"
    @State private var pomodoro = false
    @State private var breakChoice = "eyes"
    @State private var now = Date()
    @State private var didInit = false

    private let ticker = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    private var timer: ReadingTimer { ReadingTimer(store: store, key: "session", now: now) }
    private var breakTimer: ReadingTimer { ReadingTimer(store: store, key: "session-break", now: now) }

    private var breakExercise: Exercise {
        if let phase = breakTimer.timer?.phase, let ex = exercises.first(where: { $0.id == phase }) {
            return ex
        }
        return exercises.first { $0.id == breakChoice } ?? exercises[4]
    }

    private var breakStep: Int {
        guard let bt = breakTimer.timer else { return 0 }
        let count = breakExercise.steps.count
        let frac = (1 - Double(breakTimer.remaining) / bt.duration) * Double(count)
        return min(count - 1, max(0, Int(floor(frac))))
    }

    private var mode: (title: String, description: String) {
        if let m = Self.modes.first(where: { $0.minutes == minutes }) { return (m.title, m.description) }
        return ("Surprise Session", "A little time for an unexpected adventure")
    }

    private var halfway: Bool { timer.timer?.phase == "halfway" }

    var body: some View {
        content
            .onAppear(perform: bootstrap)
            .onReceive(ticker) { now = $0 }
            .onChange(of: now) { _, _ in tick() }
    }

    @ViewBuilder private var content: some View {
        switch view {
        case .complete: completeView
        case .timer:
            if timer.timer != nil { timerView } else { homeView }
        case .ready: readyView
        case .home: homeView
        }
    }

    // MARK: - Home

    private var homeView: some View {
        let today = store.state.history.filter {
            $0.kind == .session && localDay(fromISO: $0.date) == localDay()
        }
        return Screen(transitionKey: "home") {
            Header(title: "Reading Session",
                   subtitle: "Choose your time and start focusing.", pose: .reading)
            BookPickerView()

            Text(loc.t("Choose a break exercise")).folioLabel()
            FlowRow {
                ForEach(exercises) { e in
                    Chip(title: e.title, selected: breakChoice == e.id) { breakChoice = e.id }
                }
            }

            if timer.timer != nil {
                FolioButton(title: "Resume Reading Session") { view = .timer }
                Text(loc.t("Finish your current session before starting another.")).folioBody()
            } else {
                customCard
                modeGrid
                FolioButton(title: "🎲 Surprise Me", variant: .subtle) {
                    minutes = pick([10, 15, 20, 25, 30, 40, 45, 60])
                    view = .ready
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(loc.t("💡 Reading Tip")).font(.system(size: 14, weight: .bold))
                    .foregroundStyle(theme.colors.gold)
                Text(loc.t("Even 10 minutes of daily reading adds up to over 60 hours per year. Every session counts."))
                    .folioBody()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .folioCard()

            VStack(alignment: .leading, spacing: 8) {
                Text(loc.t("YOUR READING SESSIONS TODAY")).folioLabel()
                Text("\(today.count) \(loc.t("sessions ·")) \(Int(today.reduce(0) { $0 + $1.seconds }) / 60) \(loc.t("minutes read"))")
                    .folioBody()
                ForEach(today.suffix(5).reversed()) { item in
                    Text("\(loc.t(item.title)) · \(clock(item.seconds))")
                        .font(.system(size: 12)).foregroundStyle(theme.colors.faint)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .folioCard()
        }
    }

    private var customCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(loc.t("Your own session")).folioHeading()
            FolioTextField(text: $customMinutes, placeholder: "", keyboard: .numberPad, maxLength: 3)
            Chip(title: "Pomodoro · 25 min focus / 5 min break", selected: pomodoro) {
                let wasOn = pomodoro
                pomodoro.toggle()
                if !wasOn, (Int(customMinutes) ?? 0) <= 25 { customMinutes = "50" }
            }
            FolioButton(title: "Use custom time", disabled: !customMinutesValid) {
                minutes = Int(customMinutes) ?? 25
                view = .ready
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    private var customMinutesValid: Bool {
        guard !customMinutes.isEmpty, customMinutes.allSatisfy(\.isNumber),
              let value = Int(customMinutes) else { return false }
        return value >= 1 && value <= 480
    }

    private var modeGrid: some View {
        let columns = layout.singleColumn ? 1 : 2
        return LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: columns),
            spacing: 10
        ) {
            ForEach(Self.modes) { m in
                Button {
                    minutes = m.minutes
                    view = .ready
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("◷").font(.system(size: 28)).foregroundStyle(Color(hex: m.color))
                        Text("\(m.minutes) \(loc.t("min"))")
                            .font(.system(size: 23, weight: .heavy)).foregroundStyle(theme.colors.gold)
                        Text(loc.t(m.title)).font(.system(size: 14, weight: .bold))
                            .foregroundStyle(theme.colors.text)
                        Text(loc.t(m.description)).font(.system(size: 12)).lineSpacing(3)
                            .foregroundStyle(theme.colors.faint)
                    }
                    .frame(maxWidth: .infinity, minHeight: 164, alignment: .topLeading)
                    .folioCard(background: theme.colors.card)
                }
                .buttonStyle(PressableOpacity())
            }
        }
    }

    // MARK: - Ready

    private var readyView: some View {
        Screen(transitionKey: "ready") {
            BackButton(title: "Choose Another Time") { view = .home }
            VStack(spacing: 10) {
                Chip(title: "\(minutes) MIN SESSION")
                Text(loc.t(mode.title)).folioTitle(size: layout.titleSize)
                Text(loc.t(mode.description)).folioBody().multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)

            Host(pose: .reading, height: 265)

            VStack(alignment: .leading, spacing: 10) {
                Text(loc.t("GET READY")).folioLabel()
                ForEach(["📵  Phone distractions off", "📖  Book ready",
                         "🪑  Comfortable position", "💧  Water nearby"], id: \.self) { item in
                    Text(loc.t(item)).folioBody()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .folioCard()

            FolioButton(title: "Start Reading") {
                let nb: Double? = pomodoro ? 25 * 60
                    : (store.state.settings.breakEvery != 0 ? Double(store.state.settings.breakEvery * 60) : nil)
                timer.start(Double(minutes * 60), pomodoro: pomodoro, nextBreak: nb)
                view = .timer
            }
        }
    }

    // MARK: - Timer

    @ViewBuilder private var timerView: some View {
        if let t = timer.timer {
            Screen(transitionKey: "timer") {
                BackButton(title: "Sessions") { view = .home }

                if breakTimer.timer != nil {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(loc.t(breakExercise.title)).folioHeading()
                        Text(loc.t(breakExercise.steps[breakStep].text)).folioBody()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .folioCard()
                }

                Text(breakTimer.timer != nil ? loc.t("READING BREAK") : loc.t(mode.title).uppercased())
                    .folioLabel()
                    .frame(maxWidth: .infinity, alignment: .center)

                VStack(spacing: 25) {
                    if let bt = breakTimer.timer {
                        Ring(progress: Double(breakTimer.remaining) / max(1, bt.duration),
                             text: clock(breakTimer.remaining),
                             caption: loc.t("Rest your eyes and relax"))
                    } else {
                        Ring(progress: Double(timer.remaining) / max(1, t.duration),
                             text: clock(timer.remaining),
                             caption: "\((t.duration - Double(timer.remaining)) >= 0 ? Int(t.duration - Double(timer.remaining)) / 60 : 0) / \(minutes) \(loc.t("minutes"))")
                    }

                    if halfway, breakTimer.timer == nil {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(loc.t("Halfway Point")).folioHeading()
                            Text(loc.t("Time for a reading break.")).folioBody()
                            FolioButton(title: "Take Break") {
                                var updated = t
                                updated.phase = "break"
                                timer.set(updated)
                                let mins = (t.pomodoro == true) ? 5 : store.state.settings.breakMinutes
                                breakTimer.start(Double(mins * 60), phase: breakChoice)
                            }
                            FolioButton(title: "Continue Reading", variant: .secondary) {
                                resumeSession(from: t)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .folioCard()
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(minHeight: layout.timerHeight)

                if breakTimer.timer != nil {
                    FolioButton(title: breakTimer.running ? "Pause Break" : "Resume Break",
                                variant: .secondary) {
                        if breakTimer.running { breakTimer.pause() } else { breakTimer.resume() }
                    }
                    FolioButton(title: "Return to Reading") {
                        completeBreak()
                        breakTimer.clear()
                        resumeSession(from: t)
                    }
                } else {
                    if !halfway {
                        FolioButton(title: timer.running ? "Pause" : "Continue Reading",
                                    variant: .secondary) {
                            if timer.running { timer.pause() } else { timer.resume() }
                        }
                    }
                    FolioButton(title: "Take Break", variant: .secondary) {
                        timer.pause()
                        breakTimer.start(Double(store.state.settings.breakMinutes * 60), phase: breakChoice)
                    }
                    FolioButton(title: "Add 5 minutes", variant: .secondary) { timer.extend(300) }
                    FolioButton(title: "Finish Session") { finish() }
                }
            }
        }
    }

    // MARK: - Complete

    private var completeView: some View {
        let secs = Int(completedSeconds)
        let tips = ["One more chapter in your reading journey.",
                    "Small sessions build a lasting habit.",
                    "You made time for a good story."]
        return Screen(transitionKey: "complete") {
            Header(title: "Reading session complete!",
                   subtitle: "\(secs / 60) min \(secs % 60) sec of reading completed",
                   pose: .reading)
            Text(loc.t(tips[store.state.history.count % 3])).folioBody()
            if let completedId {
                JournalView(id: completedId)
            }
            FolioButton(title: "Start Another Session") { view = .home }
            BackButton(title: "Back to Sessions") { view = .home }
        }
    }

    // MARK: - Logic

    private func bootstrap() {
        guard !didInit else { return }
        didInit = true
        if let t = timer.timer {
            minutes = Int(t.duration / 60)
            view = .timer
        }
    }

    private func resumeSession(from record: TimerRecord) {
        var updated = record
        updated.phase = "continued"
        updated.deadline = Date().timeIntervalSince1970 * 1000 + Double(timer.remaining) * 1000
        timer.set(updated)
    }

    private func tick() {
        if view == .timer, let t = timer.timer {
            if timer.remaining == 0 { finish(); return }
            if let nb = t.nextBreak,
               t.duration - Double(timer.remaining) >= nb,
               timer.running, breakTimer.timer == nil {
                var updated = t
                updated.remaining = Double(timer.remaining)
                updated.deadline = nil
                updated.phase = "halfway"
                let every = (t.pomodoro == true) ? 25 : (store.state.settings.breakEvery != 0 ? store.state.settings.breakEvery : 30)
                updated.nextBreak = nb + Double(every * 60)
                timer.set(updated)
            }
        }
        if breakTimer.timer != nil, breakTimer.remaining == 0, let t = timer.timer {
            completeBreak()
            breakTimer.clear()
            resumeSession(from: t)
        }
    }

    private func completeBreak() {
        guard let bt = breakTimer.timer else { return }
        let seconds = bt.duration - Double(breakTimer.remaining)
        let date = (breakTimer.remaining == 0 && bt.deadline != nil)
            ? Date(timeIntervalSince1970: bt.deadline! / 1000) : Date()
        store.complete(Completion(id: bt.id, kind: .breakTime, title: breakExercise.title,
                                  seconds: seconds, date: ISO8601.string(from: date)))
    }

    private func finish() {
        guard let t = timer.timer else { return }
        let elapsed = t.duration - Double(timer.remaining)
        completedSeconds = elapsed
        completedId = t.id
        let date = (timer.remaining == 0 && t.deadline != nil)
            ? Date(timeIntervalSince1970: t.deadline! / 1000) : Date()
        store.complete(Completion(id: t.id, kind: .session, title: mode.title, seconds: elapsed,
                                  date: ISO8601.string(from: date),
                                  bookId: t.bookId, startPage: t.startPage))
        timer.clear()
        completeBreak()
        breakTimer.clear()
        view = .complete
    }
}
