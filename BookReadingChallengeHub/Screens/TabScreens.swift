import SwiftUI

/// Full port of src/screens/ProgressScreen.tsx — stats, calendar, achievements, history.
struct ProgressDashboardView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(AppStore.self) private var store
    @Environment(Navigator.self) private var nav

    @State private var period = 7
    @State private var kind = "all"
    @State private var visible = 20
    @State private var selectedDay: String?

    private var locale: Locale { Locale(identifier: store.state.settings.language.rawValue) }

    var body: some View {
        let days = recentDays(store.state, count: period)
        let month = recentDays(store.state, count: 35)
        let today = days.last ?? RecentDay(date: Date(), key: localDay(), summary: .empty)
        let totalSeconds = days.reduce(0.0) { $0 + $1.summary.seconds }
        let totalPages = days.reduce(0.0) { $0 + $1.summary.pages }
        let maxMin = max(1, days.map { $0.summary.seconds / 60 }.max() ?? 0)
        let badges = achievements(store.state)
        let history = store.state.history.reversed().filter { kind == "all" || $0.kind.rawValue == kind }

        return Screen {
            Header(title: "Your progress", subtitle: "Every page and every minute count.", pose: .reading)

            FlowRow {
                Chip(title: "Reading speed") { nav.push(.readingSpeed) }
                Chip(title: "Calculator") { nav.push(.calculator) }
                Chip(title: "Breaks") { nav.push(.breaks) }
                Chip(title: "Settings") { nav.push(.settings) }
            }

            Text("\(streak(store.state)) \(loc.t("day streak 🔥"))").folioTitle(size: 25)
            Text("\(loc.t("Today:")) \(Int(today.summary.seconds) / 60) / \(store.state.settings.dailyMinutes) \(loc.t("minutes ·")) \(Int(today.summary.pages)) / \(store.state.settings.dailyPages) \(loc.t("pages"))")
                .folioBody()

            FlowRow {
                ForEach([7, 30], id: \.self) { n in
                    Chip(title: n == 7 ? "Last 7 days" : "Last 30 days", selected: period == n) { period = n }
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("\(Int(totalSeconds) / 60) \(loc.t("minutes ·")) \(Int(totalPages)) \(loc.t("pages"))").folioHeading()
                barChart(days: days, maxMin: maxMin)
                Text(loc.t("Daily reading minutes · oldest to newest")).folioLabel()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .folioCard()

            Text(loc.t("Reading calendar · last 35 days")).folioHeading()
            calendar(month: month)
            if let selectedDay, let d = month.first(where: { $0.key == selectedDay }) {
                Text("\(selectedDay): \(Int(d.summary.seconds) / 60) \(loc.t("minutes ·")) \(Int(d.summary.pages)) \(loc.t("pages"))")
                    .folioBody()
            }

            Text(loc.t("Achievements")).folioHeading()
            if badges.contains(where: { $0.earned }) { Host(pose: .challenge, height: 120) }
            FlowRow {
                ForEach(badges) { b in
                    Chip(title: "\(b.earned ? "🏅" : "○") \(loc.t(b.title))", selected: b.earned)
                }
            }

            Text(loc.t("History")).folioHeading()
            FlowRow {
                ForEach(["all", "session", "challenge", "break"], id: \.self) { k in
                    Chip(title: k, selected: kind == k) { kind = k; visible = 20 }
                }
            }
            if history.isEmpty {
                Text(loc.t("Your reading history will appear here.")).folioBody()
            }
            ForEach(Array(history.prefix(visible))) { entry in
                historyCard(entry)
            }
            if visible < history.count {
                FolioButton(title: "Show more", variant: .secondary) { visible += 20 }
            }
            if !store.state.archive.isEmpty {
                Text(loc.t("Older activities are included in daily totals. Detailed history keeps the latest 2,000 activities."))
                    .folioBody()
            }
        }
    }

    private func barChart(days: [RecentDay], maxMin: Double) -> some View {
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(days) { d in
                let mins = d.summary.seconds / 60
                RoundedRectangle(cornerRadius: 2)
                    .fill(d.summary.seconds > 0 ? theme.colors.gold : theme.colors.border)
                    .frame(maxWidth: .infinity)
                    .frame(height: max(2, mins / maxMin * 110))
            }
        }
        .frame(height: 120, alignment: .bottom)
        .frame(maxWidth: .infinity)
    }

    private func calendar(month: [RecentDay]) -> some View {
        let dailyTarget = Double(store.state.settings.dailyMinutes) * 60
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
            ForEach(month) { d in
                let active = d.summary.seconds > 0 || d.summary.pages > 0
                let fillOpacity = active ? 0.45 + min(0.55, d.summary.seconds / max(1, dailyTarget) * 0.55) : 1
                Button { selectedDay = d.key } label: {
                    Text("\(Calendar.current.component(.day, from: d.date))")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(active ? (theme.dark ? Color(hex: "#211609") : .white) : theme.colors.text)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background((active ? theme.colors.gold : theme.colors.border).opacity(fillOpacity))
                        .overlay(RoundedRectangle(cornerRadius: 7)
                            .strokeBorder(theme.colors.text, lineWidth: selectedDay == d.key ? 2 : 0))
                        .clipShape(RoundedRectangle(cornerRadius: 7))
                }
                .buttonStyle(PressableOpacity())
            }
        }
    }

    private func historyCard(_ entry: Completion) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(loc.t(entry.title)).folioHeading()
            Text("\(formatted(entry.date)) · \(Int(entry.seconds) / 60) \(loc.t("min ·")) \(entry.pages ?? 0) \(loc.t("pages"))")
                .folioBody()
            if let bookId = entry.bookId {
                Text(store.state.books.first { $0.id == bookId }?.title ?? loc.t("Deleted book")).folioBody()
            }
            if let note = entry.note, !note.isEmpty { Text(note).folioBody() }
            if let rating = entry.rating, rating > 0 {
                Text(String(repeating: "★", count: rating)).folioBody()
            }
            if entry.kind != .breakTime && entry.journaled != true {
                JournalView(id: entry.id)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    private func formatted(_ iso: String) -> String {
        guard let date = ISO8601.date(from: iso) else { return iso }
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
