import SwiftUI

/// Ported from src/components/DailyInspiration.tsx.
struct DailyInspiration: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc

    private static let tips = [
        "Keep your next book within reach.",
        "Try a few pages before opening social media.",
        "A short reading session still counts.",
        "Choose a book that makes you curious.",
    ]

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good morning" }
        if hour < 18 { return "Good afternoon" }
        return "Good evening"
    }

    private var tip: String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let now = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        let dayNumber: Int
        if let date = cal.date(from: DateComponents(year: now.year, month: now.month, day: now.day)) {
            dayNumber = Int(date.timeIntervalSince1970 / 86_400)
        } else {
            dayNumber = 0
        }
        return Self.tips[((dayNumber % Self.tips.count) + Self.tips.count) % Self.tips.count]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(loc.t(greeting)).folioHeading()
            Text(loc.t(tip)).folioBody()
            Text(loc.t("Book Reading Challenge Hub says: “A page today is a step forward.”")).folioBody()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }
}
