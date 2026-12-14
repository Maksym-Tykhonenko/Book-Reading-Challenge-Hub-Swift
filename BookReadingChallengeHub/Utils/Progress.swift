import Foundation

// Ported from src/utils/progress.ts

struct RecentDay: Identifiable {
    let date: Date
    let key: String
    let summary: DaySummary
    var id: String { key }
}

struct Achievement: Identifiable {
    let id: String
    let title: String
    let earned: Bool
}

private let utcCalendar: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    return c
}()

/// Whole-day number (UTC) for a `y-m-d` key, used for streak gap maths.
private func utcDayNumber(year: Int, month: Int, day: Int) -> Int? {
    let comps = DateComponents(year: year, month: month, day: day)
    guard let date = utcCalendar.date(from: comps) else { return nil }
    return Int((date.timeIntervalSince1970 / 86_400).rounded())
}

func dailyProgress(_ state: AppData) -> [String: DaySummary] {
    var days = state.archive
    for entry in state.history {
        let key = localDay(fromISO: entry.date)
        days[key] = addToDay(days[key] ?? .empty, entry)
    }
    return days
}

func recentDays(_ state: AppData, count: Int, now: Date = Date()) -> [RecentDay] {
    let days = dailyProgress(state)
    let cal = Calendar.current
    let base = cal.startOfDay(for: now)
    return (0 ..< count).map { i in
        let shifted = cal.date(byAdding: .day, value: -count + i + 1, to: base)!
        let noon = cal.date(bySettingHour: 12, minute: 0, second: 0, of: shifted)!
        let key = localDay(noon)
        return RecentDay(date: noon, key: key, summary: days[key] ?? .empty)
    }
}

func streak(_ state: AppData, now: Date = Date()) -> Int {
    let days = dailyProgress(state)
    let cal = Calendar.current
    var date = cal.date(bySettingHour: 12, minute: 0, second: 0, of: cal.startOfDay(for: now))!
    func active() -> Bool {
        guard let d = days[localDay(date)] else { return false }
        return d.seconds > 0 || d.pages > 0
    }
    if !active() {
        date = cal.date(byAdding: .day, value: -1, to: date)!
    }
    var count = 0
    while active() {
        count += 1
        date = cal.date(byAdding: .day, value: -1, to: date)!
    }
    return count
}

func longestStreak(_ state: AppData) -> Int {
    let days = dailyProgress(state)
    let numbers: [Int] = days.keys.compactMap { key -> Int? in
        guard let d = days[key], d.seconds > 0 || d.pages > 0 else { return nil }
        let parts = key.split(separator: "-").map { Int($0) ?? 0 }
        guard parts.count == 3 else { return nil }
        return utcDayNumber(year: parts[0], month: parts[1], day: parts[2])
    }.sorted()

    var longest = 0, run = 0
    var previous: Int?
    for day in numbers {
        run = (previous.map { day - $0 == 1 } ?? false) ? run + 1 : 1
        longest = max(longest, run)
        previous = day
    }
    return longest
}

func achievements(_ state: AppData) -> [Achievement] {
    let days = Array(dailyProgress(state).values)
    let sessions = days.reduce(0) { $0 + $1.sessions }
    let challenges = days.reduce(0) { $0 + $1.challenges }
    let hours = days.reduce(0) { $0 + $1.seconds }
    return [
        Achievement(id: "first-session", title: "First session", earned: sessions > 0),
        Achievement(id: "week", title: "7-day streak", earned: longestStreak(state) >= 7),
        Achievement(id: "book", title: "First book",
                    earned: state.books.contains { $0.status == .finished }),
        Achievement(id: "challenges", title: "10 challenges", earned: challenges >= 10),
        Achievement(id: "hours", title: "10 reading hours", earned: hours >= 36_000),
    ]
}

func goalProgress(_ state: AppData, _ goal: Goal) -> Double {
    let start = ISO8601.date(from: goal.start) ?? .distantPast
    let end = ISO8601.date(from: goal.end) ?? .distantFuture
    if goal.metric == .books {
        return Double(state.books.filter { book in
            guard let f = book.finishedAt, let date = ISO8601.date(from: f) else { return false }
            return date >= start && date <= end
        }.count)
    }
    let days = dailyProgress(state)
    let cal = Calendar.current
    return days.reduce(0) { sum, pair in
        let parts = pair.key.split(separator: "-").map { Int($0) ?? 0 }
        guard parts.count == 3,
              let date = cal.date(from: DateComponents(
                  year: parts[0], month: parts[1], day: parts[2], hour: 12)) else { return sum }
        guard date >= start && date <= end else { return sum }
        return sum + (goal.metric == .pages ? pair.value.pages : pair.value.seconds / 60)
    }
}

func daysUntil(_ value: String, now: Date = Date()) -> Int {
    let parts = value.split(separator: "-").map { String($0) }
    guard value.range(of: "^\\d{4}-\\d{2}-\\d{2}$", options: .regularExpression) != nil,
          parts.count == 3, let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]),
          let target = utcDayNumber(year: y, month: m, day: d) else { return 0 }
    // Reject non-real dates (e.g. 2026-02-31) by round-tripping the components.
    let comps = utcCalendar.dateComponents([.year, .month, .day],
                                           from: utcCalendar.date(from: DateComponents(year: y, month: m, day: d))!)
    guard comps.year == y, comps.month == m, comps.day == d else { return 0 }

    let nowLocal = Calendar.current.dateComponents([.year, .month, .day], from: now)
    guard let today = utcDayNumber(year: nowLocal.year!, month: nowLocal.month!, day: nowLocal.day!) else { return 0 }
    return max(0, target - today + 1)
}
