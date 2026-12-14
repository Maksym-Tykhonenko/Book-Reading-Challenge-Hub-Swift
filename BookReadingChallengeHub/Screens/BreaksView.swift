import SwiftUI
import AVFoundation
import UIKit

/// Full port of src/screens/BreaksScreen.tsx — guided reading breaks with TTS.
struct BreaksView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(AppStore.self) private var store
    @Environment(Navigator.self) private var nav
    @Environment(\.layout) private var layout

    private enum BView { case home, active, complete }

    @State private var view: BView = .home
    @State private var exercise: Exercise = exercises[0]
    @State private var voiceError = ""
    @State private var now = Date()
    @State private var announcedIndex = -1
    @State private var didInit = false

    private let ticker = Timer.publish(every: 0.2, on: .main, in: .common).autoconnect()
    private let speaker = Speaker()

    private var timer: ReadingTimer { ReadingTimer(store: store, key: "break", now: now) }
    private var elapsed: Double { timer.timer.map { $0.duration - Double(timer.remaining) } ?? 0 }

    private func stepIndex(for elapsed: Double) -> Int {
        var boundary = 0.0
        for (i, step) in exercise.steps.enumerated() {
            boundary += Double(step.seconds)
            if elapsed < boundary { return i }
        }
        return exercise.steps.count - 1
    }
    private var index: Int { stepIndex(for: elapsed) }

    var body: some View {
        content
            .onAppear(perform: bootstrap)
            .onReceive(ticker) { now = $0 }
            .onChange(of: now) { _, _ in tick() }
            .onDisappear { speaker.stop() }
    }

    @ViewBuilder private var content: some View {
        switch view {
        case .complete: completeView
        case .active:
            if timer.timer != nil { activeView } else { homeView }
        case .home: homeView
        }
    }

    // MARK: - Home

    private var homeView: some View {
        Screen(transitionKey: "home-\(exercise.id)") {
            Header(title: "Reading Break\n& Eye Guide",
                   subtitle: "Short guided breaks for better reading.", pose: .rest)

            Chip(title: "Voice guidance", selected: store.state.settings.voiceGuidance) {
                store.update { var s = $0; s.settings.voiceGuidance.toggle(); return s }
            }
            if !voiceError.isEmpty { Text(loc.t(voiceError)).folioBody() }

            if timer.timer != nil {
                FolioButton(title: "Resume Break") { view = .active }
            }

            Text(loc.t("QUICK TIMED BREAK")).folioLabel()
            adaptiveRow {
                ForEach([1, 3, 5], id: \.self) { minutes in
                    Button {
                        if timer.timer == nil { start(timedBreak(minutes: minutes)) }
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(minutes) \(minutes == 1 ? "minute" : "minutes")")
                                .font(.system(size: 13, weight: .bold)).foregroundStyle(theme.colors.gold)
                            Text(timedBreak(minutes: minutes).title)
                                .font(.system(size: 11)).foregroundStyle(theme.colors.text)
                        }
                        .frame(maxWidth: .infinity, minHeight: 90, alignment: .topLeading)
                        .padding(12)
                        .background(theme.colors.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .opacity(timer.timer != nil ? 0.5 : 1)
                    }
                    .buttonStyle(PressableOpacity())
                    .disabled(timer.timer != nil)
                }
            }

            Text(loc.t("GUIDED EXERCISES")).folioLabel()
            ForEach(exercises) { item in
                let secs = item.steps.reduce(0) { $0 + $1.seconds }
                Tile(title: item.title, subtitle: item.description, icon: item.icon,
                     detail: "\(item.steps.count) steps · \(secs / 60) min") {
                    if timer.timer != nil { view = .active } else { start(item) }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(loc.t("💡 Reading Break Tip")).font(.system(size: 14, weight: .bold))
                    .foregroundStyle(theme.colors.gold)
                Text(loc.t("A short pause every 30–60 minutes can make reading more comfortable. Move gently within your comfort range."))
                    .folioBody()
                Text(loc.t("General relaxation reminders, not a medical program. Skip any movement that feels uncomfortable."))
                    .font(.system(size: 11)).foregroundStyle(theme.colors.faint)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .folioCard()
        }
    }

    // MARK: - Active

    @ViewBuilder private var activeView: some View {
        if let record = timer.timer {
            let step = exercise.steps[index]
            let before = exercise.steps.prefix(index).reduce(0) { $0 + $1.seconds }
            let stepRemaining = max(0, Double(step.seconds) - (elapsed - Double(before)))

            Screen(transitionKey: "active-\(exercise.id)") {
                BackButton(title: "End Break") { timer.clear(); view = .home }

                HStack(spacing: 12) {
                    Text(exercise.icon).font(.system(size: 27))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(loc.t(exercise.title)).folioHeading()
                        Text("\(loc.t("Step")) \(index + 1) \(loc.t("of")) \(exercise.steps.count)").folioBody()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(theme.colors.border)
                        Rectangle().fill(theme.colors.gold)
                            .frame(width: geo.size.width * elapsed / max(1, record.duration))
                    }
                }
                .frame(height: 4)

                Host(pose: breakPose(index: index), height: 280)

                VStack(spacing: 10) {
                    Text(loc.t(step.text)).folioHeading()
                        .font(.system(size: 20)).multilineTextAlignment(.center)
                    Ring(progress: stepRemaining / Double(max(1, step.seconds)),
                         text: "\(Int(stepRemaining))", size: 72)
                }
                .frame(maxWidth: .infinity, minHeight: 160)
                .folioCard()

                Dots(count: exercise.steps.count, index: index)

                adaptiveRow {
                    FolioButton(title: timer.running ? "Pause" : "Resume", variant: .secondary) {
                        if timer.running { timer.pause() } else { timer.resume() }
                    }
                    FolioButton(title: index == exercise.steps.count - 1 ? "Finish Break" : "Next Step →",
                                variant: .subtle) {
                        if index == exercise.steps.count - 1 {
                            finish()
                        } else {
                            let remaining = Double(timer.remaining) - stepRemaining
                            var updated = record
                            updated.remaining = remaining
                            updated.deadline = timer.running ? Date().timeIntervalSince1970 * 1000 + remaining * 1000 : nil
                            timer.set(updated)
                        }
                    }
                }
            }
        }
    }

    private func breakPose(index: Int) -> Pose {
        if exercise.id == "guided" || exercise.id.hasPrefix("timed-") {
            return index % 3 == 1 ? .welcome : .rest
        }
        return .rest
    }

    // MARK: - Complete

    private var completeView: some View {
        CompleteView(
            title: "Break Complete",
            subtitle: "Ready for another reading session?",
            primary: "Start Reading Session",
            backTitle: "Back to Breaks",
            onPrimary: { view = .home; nav.popToRoot(); nav.select(.sessions) },
            onBack: { view = .home }
        )
    }

    // MARK: - Logic

    private func bootstrap() {
        guard !didInit else { return }
        didInit = true
        if let phase = timer.timer?.phase {
            exercise = findExercise(phase)
            view = .active
            announcedIndex = -1
        }
    }

    private func findExercise(_ id: String?) -> Exercise {
        if let id, id.hasPrefix("timed-"), let n = Int(id.split(separator: "-")[1]) {
            return timedBreak(minutes: n)
        }
        return exercises.first { $0.id == id } ?? exercises[0]
    }

    private func start(_ value: Exercise) {
        exercise = value
        announcedIndex = -1
        let total = value.steps.reduce(0) { $0 + $1.seconds }
        timer.start(Double(total), phase: value.id)
        view = .active
    }

    private func tick() {
        guard view == .active, timer.timer != nil else { return }
        if timer.remaining == 0 { finish(); return }
        if timer.running, index != announcedIndex {
            announcedIndex = index
            if store.state.settings.vibration {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }
            if store.state.settings.voiceGuidance {
                speaker.speak(loc.t(exercise.steps[index].text),
                              language: store.state.settings.language.rawValue) { voiceError = $0 }
            }
        }
    }

    private func finish() {
        if let record = timer.timer {
            let date = (timer.remaining == 0 && record.deadline != nil)
                ? Date(timeIntervalSince1970: record.deadline! / 1000) : Date()
            store.complete(Completion(id: record.id, kind: .breakTime, title: exercise.title,
                                      seconds: elapsed, date: ISO8601.string(from: date)))
        }
        speaker.stop()
        timer.clear()
        view = .complete
    }

    @ViewBuilder private func adaptiveRow<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        if layout.singleColumn {
            VStack(spacing: 12) { content() }
        } else {
            HStack(alignment: .top, spacing: 12) { content() }
        }
    }
}

/// Thin AVSpeechSynthesizer wrapper (react-native-tts equivalent).
final class Speaker {
    private let synth = AVSpeechSynthesizer()
    private static let langMap = ["en": "en-US", "uk": "uk-UA", "ru": "ru-RU"]

    func speak(_ text: String, language: String, onError: (String) -> Void) {
        let code = Speaker.langMap[language] ?? "en-US"
        guard AVSpeechSynthesisVoice(language: code) != nil else {
            onError("Voice guidance is unavailable. Install a voice for this language in system settings.")
            return
        }
        synth.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: code)
        synth.speak(utterance)
    }

    func stop() { synth.stopSpeaking(at: .immediate) }
}
