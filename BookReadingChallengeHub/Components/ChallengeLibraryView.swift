import SwiftUI

/// Ported from src/components/ChallengeLibrary.tsx — custom challenges + goals.
struct ChallengeLibraryView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(AppStore.self) private var store

    let onSelect: (Challenge) -> Void

    @State private var title = ""
    @State private var difficulty: Difficulty = .easy
    @State private var goal = "3"
    @State private var metric: GoalMetric = .books
    @State private var period = 30
    @State private var expanded = false

    private var allChallenges: [Challenge] {
        Challenges.all + store.state.customChallenges.map(Challenge.init(custom:))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            FolioButton(title: expanded ? "Hide challenge library" : "My challenges & goals",
                        variant: .secondary) { expanded.toggle() }

            if expanded {
                Text(loc.t("Create a challenge")).folioHeading()
                FolioTextField(text: $title, placeholder: "Your reading challenge", maxLength: 300)
                FlowRow {
                    ForEach(Difficulty.allCases, id: \.self) { d in
                        Chip(title: d.rawValue, selected: difficulty == d) { difficulty = d }
                    }
                }
                FolioButton(title: "Create challenge",
                            disabled: title.trimmingCharacters(in: .whitespaces).isEmpty) {
                    createChallenge()
                }

                Text(loc.t("Favorites & custom challenges")).folioHeading()
                ForEach(favoritesAndCustom) { challenge in
                    FolioButton(title: challenge.title, variant: .secondary) { onSelect(challenge) }
                }

                Text(loc.t("Repeat a completed challenge")).folioHeading()
                ForEach(repeatable) { challenge in
                    FolioButton(title: challenge.title, variant: .secondary) { onSelect(challenge) }
                }

                Text(loc.t("Weekly & monthly goals")).folioHeading()
                FolioTextField(text: $goal, placeholder: "", keyboard: .numberPad, maxLength: 5)
                FlowRow {
                    ForEach(GoalMetric.allCasesOrdered, id: \.self) { m in
                        Chip(title: m.rawValue, selected: metric == m) { metric = m }
                    }
                    ForEach([7, 30], id: \.self) { n in
                        Chip(title: "\(n) days", selected: period == n) { period = n }
                    }
                }
                FolioButton(title: "Add reading goal",
                            disabled: !(Int(goal).map { $0 >= 1 } ?? false)) {
                    addGoal()
                }

                ForEach(store.state.goals) { g in
                    goalCard(g)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    private var favoritesAndCustom: [Challenge] {
        allChallenges.filter { store.state.favorites.contains($0.id) || $0.id.hasPrefix("custom-") }
    }

    private var repeatable: [Challenge] {
        var seen = Set<String>()
        var ids: [String] = []
        for h in store.state.history where h.kind == .challenge {
            let id = h.challengeId ?? allChallenges.first { $0.title == h.title }?.id
            if let id, !seen.contains(id) { seen.insert(id); ids.append(id) }
        }
        return ids.suffix(20).compactMap { id in allChallenges.first { $0.id == id } }
    }

    private func goalCard(_ g: Goal) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(g.title).folioHeading()
            Text("\(Int(goalProgress(store.state, g))) / \(Int(g.target)) · \(endDate(g))").folioBody()
            FolioButton(title: "Remove goal", variant: .subtle) {
                store.update { var s = $0; s.goals.removeAll { $0.id == g.id }; return s }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    private func endDate(_ g: Goal) -> String {
        guard let date = ISO8601.date(from: g.end) else { return "" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: store.state.settings.language.rawValue)
        formatter.dateStyle = .short
        return formatter.string(from: date)
    }

    private func createChallenge() {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        store.update { state in
            var next = state
            next.customChallenges.append(CustomChallenge(
                id: "custom-\(Int(Date().timeIntervalSince1970 * 1000))",
                title: trimmed, category: "Custom", difficulty: difficulty,
                estimate: "At your pace", packs: [], seconds: nil, pages: nil, tags: ["custom"]
            ))
            return next
        }
        title = ""
    }

    private func addGoal() {
        guard let target = Int(goal), target >= 1 else { return }
        let start = Calendar.current.startOfDay(for: Date())
        let end = Calendar.current.date(byAdding: .day, value: period, to: start)!
            .addingTimeInterval(-0.001)
        store.update { state in
            var next = state
            next.goals.append(Goal(
                id: "goal-\(Int(Date().timeIntervalSince1970 * 1000))",
                title: "\(target) \(metric.rawValue) / \(period) days",
                metric: metric, target: Double(target),
                start: ISO8601.string(from: start), end: ISO8601.string(from: end)
            ))
            return next
        }
    }
}

extension GoalMetric {
    static var allCasesOrdered: [GoalMetric] { [.books, .pages, .minutes] }
}
