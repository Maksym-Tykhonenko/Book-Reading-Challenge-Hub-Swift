import Foundation

// Ported from src/utils/reading.ts

func pick<T>(_ items: [T]) -> T {
    items[Int.random(in: 0 ..< items.count)]
}

/// mm:ss formatter matching `clock` in reading.ts.
func clock(_ seconds: Double) -> String {
    let safe = max(0, seconds)
    let mins = Int(safe / 60)
    let secs = Int(safe.truncatingRemainder(dividingBy: 60))
    return String(format: "%02d:%02d", mins, secs)
}

func clock(_ seconds: Int) -> String { clock(Double(seconds)) }

func readingPlan(total: Int, current: Int, mode: CalcMode, amount: Int) -> [PlanDayEntry] {
    guard total >= 1, current >= 0, current < total, amount >= 1,
          total <= 100_000, amount <= 10_000 else {
        return []
    }
    let remaining = total - current
    let days = mode == .days ? min(amount, remaining) : Int(ceil(Double(remaining) / Double(amount)))
    guard days > 0 else { return [] }
    var cursor = current
    return (0 ..< days).map { index in
        let pages: Int
        if mode == .days {
            pages = remaining / days + (index < remaining % days ? 1 : 0)
        } else {
            pages = min(amount, total - cursor)
        }
        let from = cursor + 1
        cursor += pages
        return PlanDayEntry(day: index + 1, pages: pages, from: from, to: cursor)
    }
}

/// Local calendar key, non-padded `y-m-d`, matching `localDay` in reading.ts.
func localDay(_ date: Date = Date()) -> String {
    let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
    return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
}
