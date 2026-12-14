import SwiftUI

/// Full port of src/screens/ChallengesScreen.tsx — the 7-state challenge flow.
struct ChallengesView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(AppStore.self) private var store
    @Environment(\.layout) private var layout

    private enum ChView { case home, card, active, wheel, packs, pack, complete }

    private static let segments = [
        "Pages", "Time", "Genre", "Classic",
        "Random Book", "Reading Place", "Weekend", "Surprise",
    ]

    @State private var view: ChView = .home
    @State private var challenge: Challenge = Challenges.all.first ?? Challenges.generate()
    @State private var category: String?
    @State private var pack: String?
    @State private var wheelResult = false
    @State private var page = ""
    @State private var now = Date()
    @State private var didInit = false

    @State private var showReplaceAlert = false
    @State private var showRecordAlert = false
    @State private var showCheckPageAlert = false

    private let ticker = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    private var allChallenges: [Challenge] {
        Challenges.all + store.state.customChallenges.map(Challenge.init(custom:))
    }
    private var timer: ReadingTimer { ReadingTimer(store: store, key: "challenge", now: now) }
    private var transitionKey: String { "\(viewName)-\(challenge.id)-\(pack ?? "")" }

    var body: some View {
        content
            .onAppear(perform: bootstrap)
            .onReceive(ticker) { now = $0 }
            .onChange(of: now) { _, _ in autoFinishIfDue() }
            .alert(loc.t("Replace current challenge?"), isPresented: $showReplaceAlert) {
                Button(loc.t("Keep Current"), role: .cancel) {}
                Button(loc.t("Start New")) { begin() }
            } message: {
                Text(loc.t("Your unfinished challenge will be replaced."))
            }
            .alert(loc.t("Record your pages"), isPresented: $showRecordAlert) {
                Button(loc.t("OK"), role: .cancel) {}
            } message: {
                Text(loc.t("Select a book before starting and record enough new pages within its page count."))
            }
            .alert(loc.t("Check the page number"), isPresented: $showCheckPageAlert) {
                Button(loc.t("OK"), role: .cancel) {}
            }
    }

    @ViewBuilder private var content: some View {
        switch view {
        case .complete: completeView
        case .active: activeView
        case .card: cardView
        case .wheel: wheelView
        case .packs: packsView
        case .pack: packView
        case .home: homeView
        }
    }

    // MARK: - Home

    private var homeView: some View {
        Screen(transitionKey: transitionKey) {
            Header(title: "Book Challenge\nGenerator",
                   subtitle: "Get a new reading challenge in one tap.",
                   pose: .challenge)

            ChallengeLibraryView { show($0) }

            if store.state.activeChallenge != nil {
                FolioButton(title: "Resume Active Challenge", variant: .secondary) {
                    challenge = allChallenges.first { $0.id == store.state.activeChallenge }
                        ?? Challenges.all.first ?? challenge
                    view = .active
                }
            }

            FolioButton(title: "✦ Generate Challenge") {
                pack = nil
                show(Challenges.generate(category: category))
            }

            CategoryRow {
                ForEach(Challenges.categories, id: \.self) { item in
                    Chip(title: item, selected: category == item) {
                        category = category == item ? nil : item
                    }
                }
            }

            Tile(title: "Challenge Wheel",
                 subtitle: "Spin to discover your challenge category",
                 icon: "🔮") {
                pack = nil
                view = .wheel
            }
            Tile(title: "Challenge Packs",
                 subtitle: "Curated collections for every reading mood",
                 icon: "📚") { view = .packs }
            Tile(title: "Quick Challenge",
                 subtitle: "An instant random challenge. No selection needed.",
                 icon: "⚡") {
                pack = "Quick Challenges"
                show(Challenges.generate(pack: "Quick Challenges"))
            }

            VStack(alignment: .leading, spacing: 12) {
                Text(loc.t("YOUR COMPLETED CHALLENGES")).folioLabel()
                Text("\(store.state.history.filter { $0.kind == .challenge }.count)")
                    .folioHeading().foregroundStyle(theme.colors.gold)
                Text(loc.t("Every page is a little adventure.")).folioBody()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .folioCard()
        }
    }

    // MARK: - Card

    private var cardView: some View {
        Screen(transitionKey: transitionKey) {
            BackButton(title: wheelResult ? "Spin Again" : "Back") {
                view = wheelResult ? .wheel : (pack != nil ? .pack : .home)
            }
            if wheelResult {
                Text(loc.t("Your Challenge")).folioHeading()
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            VStack(alignment: .leading, spacing: 15) {
                Text("\(loc.t(challenge.category).uppercased()) \(loc.t("CHALLENGE"))")
                    .font(.system(size: 11, weight: .bold)).tracking(1)
                    .foregroundStyle(Color(hex: "#6C4709"))
                Text(loc.t(challenge.title))
                    .font(.system(size: 23, weight: .heavy))
                    .foregroundStyle(Color(hex: "#211307"))
                Text("\(loc.t(challenge.difficulty)) · \(challenge.estimate)")
                    .font(.system(size: 12))
                    .foregroundStyle(Color(hex: "#624313"))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
            .background(
                LinearGradient(colors: [Color(hex: "#F7CE37"), Color(hex: "#DB8100")],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 22))

            Host(pose: .challenge, height: 330)
            BookPickerView()

            Chip(title: store.state.favorites.contains(challenge.id) ? "★ Saved" : "☆ Save favorite",
                 selected: store.state.favorites.contains(challenge.id)) {
                toggleFavorite()
            }

            FolioButton(title: "Start Challenge") { start() }
            FolioButton(title: wheelResult ? "Spin Again" : "Generate Another", variant: .secondary) {
                if wheelResult { view = .wheel }
                else { show(Challenges.generate(category: category, pack: pack)) }
            }
        }
    }

    // MARK: - Active

    private var activeView: some View {
        Screen(transitionKey: transitionKey) {
            BackButton { view = .home }
            Chip(title: "● ACTIVE CHALLENGE")
            Text(loc.t(challenge.title)).folioHeading()

            VStack(spacing: 22) {
                if let record = timer.timer {
                    Ring(progress: Double(timer.remaining) / max(1, record.duration),
                         text: clock(timer.remaining),
                         caption: loc.t(timer.running ? "remaining" : "paused"))
                } else {
                    Host(pose: .reading, height: 320)
                    Text(loc.t("Enjoy your book. Complete your challenge when you are ready."))
                        .folioBody()
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: layout.timerHeight)

            if timer.timer != nil {
                FolioButton(title: timer.running ? "Pause" : "Resume", variant: .secondary) {
                    if timer.running { timer.pause() } else { timer.resume() }
                }
            }
            if store.state.challengeBookId != nil {
                FolioTextField(text: $page, placeholder: "Page reached",
                               keyboard: .numberPad, maxLength: 6)
            }
            FolioButton(title: "Complete Challenge ✓") { finish() }
        }
    }

    // MARK: - Wheel

    private var wheelView: some View {
        Screen(transitionKey: transitionKey) {
            BackButton { view = .home }
            Text(loc.t("Challenge Wheel")).folioHeading()
                .frame(maxWidth: .infinity, alignment: .center)
            Text(loc.t("Spin to discover your challenge category")).folioBody()
                .frame(maxWidth: .infinity, alignment: .center)
                .multilineTextAlignment(.center)
            WheelView(items: Self.segments) { value in
                let cat: String?
                switch value {
                case "Random Book": cat = "Book Choice"
                case "Reading Place": cat = "Experience"
                case "Surprise": cat = nil
                default: cat = value
                }
                show(Challenges.generate(category: cat), fromWheel: true)
            }
            Text(loc.t("SEGMENTS")).folioLabel()
            FlowRow {
                ForEach(Self.segments, id: \.self) { Chip(title: $0) }
            }
        }
    }

    // MARK: - Packs

    private var packsView: some View {
        Screen(transitionKey: transitionKey) {
            BackButton { view = .home }
            Text(loc.t("Challenge Packs")).folioTitle(size: layout.titleSize)
            Text(loc.t("Curated collections for every reader")).folioBody()
            ForEach(Challenges.packs, id: \.name) { item in
                Tile(title: item.name, subtitle: item.description, icon: item.icon,
                     detail: "\(Challenges.packChallenges(item.name).count) challenges") {
                    pack = item.name
                    view = .pack
                }
            }
        }
    }

    private var packView: some View {
        Screen(transitionKey: transitionKey) {
            BackButton { view = .packs }
            Text(pack ?? "").folioTitle(size: layout.titleSize)
            FolioButton(title: "Generate from this Pack") {
                show(Challenges.generate(pack: pack))
            }
            ForEach(Challenges.packChallenges(pack ?? "")) { item in
                Tile(title: item.title, subtitle: "\(item.category) · \(item.estimate)", icon: "📖") {
                    show(item)
                }
            }
        }
    }

    // MARK: - Complete

    private var completeView: some View {
        CompleteView(
            title: "Challenge Complete!",
            subtitle: challenge.title,
            primary: "New Challenge",
            backTitle: "Back to Challenges",
            onPrimary: { show(Challenges.generate()) },
            onBack: { view = .home }
        )
    }

    // MARK: - Logic

    private var viewName: String {
        switch view {
        case .home: return "home"
        case .card: return "card"
        case .active: return "active"
        case .wheel: return "wheel"
        case .packs: return "packs"
        case .pack: return "pack"
        case .complete: return "complete"
        }
    }

    private func bootstrap() {
        guard !didInit else { return }
        didInit = true
        if let active = store.state.activeChallenge {
            challenge = allChallenges.first { $0.id == active } ?? Challenges.all.first ?? challenge
            view = .active
        }
    }

    private func show(_ value: Challenge, fromWheel: Bool = false) {
        challenge = value
        wheelResult = fromWheel
        view = .card
    }

    private func toggleFavorite() {
        store.update { value in
            var next = value
            if let index = next.favorites.firstIndex(of: challenge.id) {
                next.favorites.remove(at: index)
            } else {
                next.favorites.append(challenge.id)
            }
            return next
        }
    }

    private func start() {
        if store.state.activeChallenge != nil { showReplaceAlert = true } else { begin() }
    }

    private func begin() {
        page = ""
        timer.clear()
        store.update { value in
            var next = value
            next.activeChallenge = challenge.id
            next.challengeBookId = value.currentBookId
            next.challengeStartPage = value.books.first { $0.id == value.currentBookId }?.current ?? 0
            return next
        }
        if let seconds = challenge.seconds { timer.start(Double(seconds)) }
        view = .active
    }

    private func autoFinishIfDue() {
        if view == .active, timer.timer != nil, timer.remaining == 0 { finish() }
    }

    private func finish() {
        let book = store.state.books.first { $0.id == store.state.challengeBookId }
        let trimmed = page.trimmingCharacters(in: .whitespaces)
        let hasInput = !trimmed.isEmpty
        let end = hasInput ? Int(trimmed) : nil

        if let required = challenge.pages {
            let ok = book != nil && end != nil
                && end! >= book!.current
                && (end! - store.state.challengeStartPage) >= required
                && end! <= book!.total
            if !ok { showRecordAlert = true; return }
        }
        if hasInput {
            let ok = end != nil && book != nil && end! >= book!.current && end! <= book!.total
            if !ok { showCheckPageAlert = true; return }
        }

        let record = timer.timer
        let seconds = record.map { $0.duration - Double(timer.remaining) } ?? 0
        let completionDate: Date = (timer.remaining == 0 && record?.deadline != nil)
            ? Date(timeIntervalSince1970: record!.deadline! / 1000)
            : Date()
        let completionPages = (book != nil && end != nil) ? (end! - book!.current) : 0

        store.complete(Completion(
            id: record?.id ?? "challenge-\(challenge.id)-\(Int(Date().timeIntervalSince1970 * 1000))",
            kind: .challenge,
            title: challenge.title,
            seconds: seconds,
            date: ISO8601.string(from: completionDate),
            bookId: store.state.challengeBookId,
            startPage: store.state.challengeStartPage,
            endPage: end,
            pages: completionPages,
            challengeId: challenge.id,
            journaled: end != nil
        ))

        if let book, let end {
            store.update { value in
                var updated = book
                updated.current = end
                updated.status = end == book.total ? .finished : .reading
                return (try? saveBook(value, updated)) ?? value
            }
        }
        timer.clear()
        store.update { var next = $0; next.activeChallenge = nil; return next }
        view = .complete
    }
}
