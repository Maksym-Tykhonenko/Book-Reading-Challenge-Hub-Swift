import SwiftUI

/// Full port of src/screens/DiscoveryScreen.tsx — the book discovery wheel.
struct DiscoverView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(AppStore.self) private var store
    @Environment(\.layout) private var layout

    private enum DView { case home, genre, result }

    @State private var view: DView = .home
    @State private var locked: Set<String> = []
    @State private var spinning = false
    @State private var spinToken = 0
    @State private var didInit = false

    private var result: Discovery? { store.state.discovery }

    private var genrePool: [Genre] {
        let preferred = genres.filter { store.state.settings.genres.contains($0.name) }
        return preferred.isEmpty ? genres : preferred
    }

    var body: some View {
        content.onAppear(perform: bootstrap)
    }

    @ViewBuilder private var content: some View {
        switch view {
        case .genre:
            if let result { genreView(result) } else { homeView }
        case .result:
            if let result { resultView(result) } else { homeView }
        case .home: homeView
        }
    }

    // MARK: - Home

    private var homeView: some View {
        Screen(transitionKey: "home") {
            Header(title: "Book Discovery\nWheel",
                   subtitle: "Spin for your next book direction.", pose: .welcome)

            WheelView(items: genres.map(\.name),
                      onResult: { choose($0) },
                      onSpinningChange: { spinning = $0 },
                      spinToken: spinToken,
                      onToken: { randomize(all: true, selectedGenre: $0) })

            FolioButton(title: spinning ? "Spinning…" : "ϟ Quick Discovery", disabled: spinning) {
                spinToken += 1
            }
            Text(loc.t("Spin for a genre and a complete recommendation"))
                .folioBody().font(.system(size: 12))
                .frame(maxWidth: .infinity).multilineTextAlignment(.center)

            if !store.state.discoveries.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text(loc.t("Past discoveries")).folioHeading()
                    FlowRow {
                        ForEach(Array(store.state.discoveries.suffix(10).reversed().enumerated()), id: \.offset) { _, item in
                            Chip(title: "\(item.genre) · \(item.mood ?? "")") {
                                store.update { var s = $0; s.discovery = item; return s }
                                view = .result
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .folioCard()
            }

            Text(loc.t("ALL GENRES")).folioLabel()
            CategoryRow {
                ForEach(genres) { item in
                    Chip(title: item.name, action: spinning ? nil : { choose(item.name) })
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                Text(loc.t("LITERARY UNIVERSE")).folioLabel()
                    .frame(maxWidth: .infinity, alignment: .center)
                Bookshelf()
            }
            .frame(maxWidth: .infinity)
            .folioCard()

            randomizedCard
        }
    }

    private var randomizedCard: some View {
        let items: [(String, String)] = [
            ("🎭 Genre", "16 genres"),
            ("📏 Length", "Short / Medium / Long"),
            ("🕰 Era", "5 time periods"),
            ("✨ Mood", "9 atmospheres"),
            ("🗺 Setting", "8 environments"),
        ]
        let columns = layout.singleColumn ? 1 : 2
        return VStack(alignment: .leading, spacing: 12) {
            Text(loc.t("What gets randomized?")).font(.system(size: 14, weight: .bold))
                .foregroundStyle(theme.colors.gold)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .topLeading),
                                     count: columns), spacing: 10) {
                ForEach(items, id: \.0) { title, detail in
                    VStack(alignment: .leading, spacing: 5) {
                        Text(loc.t(title)).foregroundStyle(theme.colors.text)
                        Text(loc.t(detail)).font(.system(size: 12)).foregroundStyle(theme.colors.faint)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    // MARK: - Genre

    private func genreView(_ result: Discovery) -> some View {
        Screen(transitionKey: "genre-\(result.genre)") {
            BackButton(title: "Spin Again") { view = .home }
            VStack(spacing: 10) {
                Text(loc.t("YOUR NEXT GENRE")).folioLabel()
                Text(loc.t(result.genre))
                    .font(FolioFont.serif(40, weight: .bold))
                    .foregroundStyle(theme.colors.gold)
                    .multilineTextAlignment(.center)
                Text(loc.t(genre(named: result.genre)?.description ?? "")).folioBody()
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 24)

            Host(height: 280)

            VStack(alignment: .leading, spacing: 12) {
                Text(loc.t("Want more detail? Add random criteria:")).folioBody()
                FlowRow {
                    ForEach(["Length", "Era", "Mood", "Setting"], id: \.self) { Chip(title: $0) }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .folioCard()

            FolioButton(title: "Add Random Criteria") { randomize(all: false) }
            FolioButton(title: "Spin Again", variant: .secondary) { view = .home }
        }
    }

    // MARK: - Result

    private func resultView(_ result: Discovery) -> some View {
        let columns = layout.singleColumn ? 1 : 2
        let criteria: [(String, String)] = [
            ("length", result.length ?? ""), ("era", result.era ?? ""),
            ("mood", result.mood ?? ""), ("setting", result.setting ?? ""),
        ]
        return Screen(transitionKey: "result-\(result.genre)-\(result.mood ?? "")") {
            BackButton { view = .home }
            Text(loc.t("YOUR NEXT BOOK")).folioLabel()
                .frame(maxWidth: .infinity, alignment: .center).padding(.top, 20)
            Text(loc.t("Book Discovery")).folioTitle(size: layout.titleSize)
                .frame(maxWidth: .infinity, alignment: .center)

            VStack(alignment: .leading, spacing: 18) {
                Text("📚 \(loc.t(result.genre))").folioHeading().foregroundStyle(theme.colors.gold)
                Text(loc.t(genre(named: result.genre)?.description ?? "")).folioBody()

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .topLeading),
                                         count: columns), spacing: 10) {
                    ForEach(criteria, id: \.0) { key, value in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(loc.t(key).uppercased()).folioLabel()
                            Text(loc.t(value)).font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(theme.colors.text)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(theme.colors.card)
                        .clipShape(RoundedRectangle(cornerRadius: 13))
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(loc.t("YOUR RECOMMENDATION")).folioLabel().foregroundStyle(theme.colors.gold)
                    Text(recommendation(result)).folioBody().italic()
                        .foregroundStyle(theme.colors.text)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(Color(hex: "#3C3033"))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color(hex: "#665226"), lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .folioCard(background: theme.colors.raised)

            HStack(spacing: 12) {
                Host(height: 140).frame(width: 70)
                Text(loc.t("Use these criteria when browsing your bookshelf, a library, or a bookstore to find your next perfect read."))
                    .folioBody().frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .folioCard()

            Text(loc.t("Lock criteria before spinning again")).folioLabel()
            FlowRow {
                ForEach(["genre", "length", "era", "mood", "setting"], id: \.self) { key in
                    Chip(title: "\(locked.contains(key) ? "🔒" : "○") \(key)",
                         selected: locked.contains(key)) {
                        if locked.contains(key) { locked.remove(key) } else { locked.insert(key) }
                    }
                }
            }

            BookSearchView(initialQuery: "subject:\(loc.t(result.genre))")
            Text(loc.t("Catalog results match the genre. Check the book description for mood, setting and length."))
                .folioBody()

            FolioButton(title: "Randomize Everything") { randomize(all: true) }
            FolioButton(title: "Generate Again", variant: .secondary) { randomize(all: false) }
            FolioButton(title: "Change Genre", variant: .secondary) { view = .home }
        }
    }

    // MARK: - Logic

    private func bootstrap() {
        guard !didInit else { return }
        didInit = true
        if let d = store.state.discovery {
            view = d.length != nil ? .result : .genre
        }
    }

    private func recommendation(_ r: Discovery) -> String {
        let lengthShort = (r.length ?? "").components(separatedBy: " (").first ?? ""
        return "\(loc.t("Try a")) \(lengthShort.lowercased()) \(r.genre.lowercased()) "
            + "\(loc.t("book from")) \(r.era ?? "")\(loc.t(", with a")) "
            + "\(r.mood?.lowercased() ?? "") \(loc.t("tone, set in")) \(r.setting?.lowercased() ?? "")."
    }

    private func choose(_ name: String) {
        store.update { var s = $0; s.discovery = Discovery(genre: name, length: nil, era: nil, mood: nil, setting: nil); return s }
        view = .genre
    }

    private func randomize(all: Bool, selectedGenre: String? = nil) {
        store.update { value in
            var next = value
            var d = Discovery(
                genre: selectedGenre ?? (all ? pick(genrePool).name : (value.discovery?.genre ?? pick(genrePool).name)),
                length: pick(DiscoveryCriteria.length),
                era: pick(DiscoveryCriteria.era),
                mood: pick(DiscoveryCriteria.mood),
                setting: pick(DiscoveryCriteria.setting)
            )
            for key in locked {
                switch key {
                case "genre": if let p = value.discovery?.genre { d.genre = p }
                case "length": if let p = value.discovery?.length { d.length = p }
                case "era": if let p = value.discovery?.era { d.era = p }
                case "mood": if let p = value.discovery?.mood { d.mood = p }
                case "setting": if let p = value.discovery?.setting { d.setting = p }
                default: break
                }
            }
            next.discovery = d
            next.discoveries = Array((value.discoveries + [d]).suffix(200))
            return next
        }
        view = .result
    }
}
