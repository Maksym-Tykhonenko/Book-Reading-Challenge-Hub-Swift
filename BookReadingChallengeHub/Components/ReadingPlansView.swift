import SwiftUI
import UIKit

/// Wraps a URL so it can drive a `.sheet(item:)`.
struct ShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

/// UIKit share sheet bridged for SwiftUI.
struct ShareSheet: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// Ported from src/components/ReadingPlans.tsx — measured pace + saved plan + ICS export.
struct ReadingPlansView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(AppStore.self) private var store

    @State private var error = ""
    @State private var visible = 30
    @State private var shareItem: ShareItem?

    private var book: Book? { store.state.books.first { $0.id == store.state.currentBookId } }

    var body: some View {
        if let book {
            card(book)
                .sheet(item: $shareItem) { ShareSheet(url: $0.url) }
        }
    }

    private func card(_ book: Book) -> some View {
        let plan = store.state.plans[book.id]
        let recorded = store.state.history.filter { $0.bookId == book.id && ($0.pages ?? 0) > 0 && $0.seconds > 0 }
        let seconds = recorded.reduce(0.0) { $0 + $1.seconds }
        let pages = recorded.reduce(0) { $0 + ($1.pages ?? 0) }

        let cal = Calendar.current
        let cutoff = cal.date(byAdding: .day, value: -29, to: cal.startOfDay(for: Date()))!
        let recent = store.state.history.filter {
            $0.bookId == book.id && (ISO8601.date(from: $0.date) ?? .distantPast) >= cutoff
        }
        let activeDays = Set(recent.filter { ($0.pages ?? 0) > 0 }.map { localDay(ISO8601.date(from: $0.date) ?? Date()) })
        let pace = Double(recent.reduce(0) { $0 + ($1.pages ?? 0) }) / Double(max(1, activeDays.count))

        return VStack(alignment: .leading, spacing: 12) {
            Text(book.title).folioHeading()

            if pages > 0 {
                Text("\(loc.t("Your measured pace:")) \(String(format: "%.1f", seconds / 60 / Double(pages))) \(loc.t("minutes per page"))")
                    .folioBody()
                FolioButton(title: "Use measured speed", variant: .secondary) {
                    store.update { var s = $0; s.calculator.speed = seconds / 60 / Double(pages); return s }
                }
            }

            if pace > 0 {
                Text("\(loc.t("At your pace on reading days: finish around")) \(finishDate(book: book, pace: pace))\(loc.t(". Based on this book’s logged reading days in the last 30 days."))")
                    .folioBody()
            }

            if let plan {
                Text("\(loc.t("Saved plan ·")) \(plan.done.count)/\(plan.days.count) \(loc.t("days"))").folioHeading()
                ForEach(plan.days.prefix(visible), id: \.day) { day in
                    Chip(title: "\(plan.done.contains(day.day) ? "✓" : "○") Day \(day.day): \(day.from)–\(day.to)",
                         selected: plan.done.contains(day.day)) {
                        toggleDone(book: book, day: day.day)
                    }
                }
                if visible < plan.days.count {
                    FolioButton(title: "Show More Days", variant: .secondary) { visible += 30 }
                }
                if !error.isEmpty { Text(loc.t(error)).folioBody() }
                FolioButton(title: "Export calendar plan", variant: .secondary) { exportCalendar(book: book, plan: plan) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    private func finishDate(book: Book, pace: Double) -> String {
        let daysLeft = Int(ceil(Double(book.total - book.current) / max(pace, 0.001)))
        let date = Calendar.current.date(byAdding: .day, value: daysLeft, to: Date()) ?? Date()
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: store.state.settings.language.rawValue)
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }

    private func toggleDone(book: Book, day: Int) {
        store.update { value in
            guard var plan = value.plans[book.id] else { return value }
            if let index = plan.done.firstIndex(of: day) { plan.done.remove(at: index) } else { plan.done.append(day) }
            var next = value
            next.plans[book.id] = plan
            return next
        }
    }

    private func exportCalendar(book: Book, plan: ReadingPlan) {
        func escape(_ v: String) -> String {
            v.replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\n", with: "\\n")
                .replacingOccurrences(of: ",", with: "\\,")
                .replacingOccurrences(of: ";", with: "\\;")
        }
        let cal = Calendar.current
        func dateStr(_ d: Date) -> String {
            let c = cal.dateComponents([.year, .month, .day], from: d)
            return String(format: "%04d%02d%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
        }
        let stampFmt = DateFormatter()
        stampFmt.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        stampFmt.timeZone = TimeZone(identifier: "UTC")
        let stamp = stampFmt.string(from: Date())
        let created = ISO8601.date(from: plan.created) ?? Date()

        let events = plan.days.map { day -> String in
            let from = cal.date(byAdding: .day, value: day.day - 1, to: created) ?? created
            let to = cal.date(byAdding: .day, value: 1, to: from) ?? from
            return [
                "BEGIN:VEVENT",
                "UID:\(book.id)-\(day.day)@folio",
                "DTSTAMP:\(stamp)",
                "DTSTART;VALUE=DATE:\(dateStr(from))",
                "DTEND;VALUE=DATE:\(dateStr(to))",
                "SUMMARY:\(escape(book.title)) - pages \(day.from)-\(day.to)",
                "END:VEVENT",
            ].joined(separator: "\r\n")
        }
        let ics = (["BEGIN:VCALENDAR", "VERSION:2.0",
                    "PRODID:-//Book Reading Challenge Hub//Reading Plan//EN"]
                   + events + ["END:VCALENDAR"]).joined(separator: "\r\n")

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("reading-plan.ics")
        do {
            try ics.write(to: url, atomically: true, encoding: .utf8)
            shareItem = ShareItem(url: url)
        } catch {
            self.error = "Could not export calendar. Please try again."
        }
    }
}
