import Foundation

// Ported from src/data/challenges.ts + challengeCatalog.json.
struct Challenge: Codable, Identifiable, Equatable {
    let id: String
    let category: String
    let title: String
    let difficulty: String
    let estimate: String
    var seconds: Int?
    var pages: Int?
    var tags: [String]?
    let packs: [String]

    init(id: String, category: String, title: String, difficulty: String, estimate: String,
         seconds: Int? = nil, pages: Int? = nil, tags: [String]? = nil, packs: [String]) {
        self.id = id; self.category = category; self.title = title
        self.difficulty = difficulty; self.estimate = estimate
        self.seconds = seconds; self.pages = pages; self.tags = tags; self.packs = packs
    }

    /// Bridge a user-created CustomChallenge into the Challenge shape.
    init(custom: CustomChallenge) {
        id = custom.id
        category = custom.category
        title = custom.title
        difficulty = custom.difficulty.rawValue
        estimate = custom.estimate
        seconds = custom.seconds.map { Int($0) }
        pages = custom.pages
        tags = custom.tags
        packs = custom.packs
    }
}

struct ChallengePack {
    let name: String
    let icon: String
    let description: String
}

enum Challenges {
    static let categories = ["Pages", "Time", "Genre", "Book Choice", "Experience", "Weekend"]

    static let catalog: [Challenge] = {
        guard let url = Bundle.main.url(forResource: "challengeCatalog", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([Challenge].self, from: data) else {
            return []
        }
        return decoded
    }()

    static let all: [Challenge] = catalog + [
        Challenge(id: "summer-1", category: "Experience",
                  title: "Read outside in the shade for 15 minutes", difficulty: "Easy",
                  estimate: "15 min", seconds: 900, tags: ["summer", "outdoors"], packs: ["Summer Reading"]),
        Challenge(id: "winter-1", category: "Time",
                  title: "Make a warm drink and read for 30 minutes", difficulty: "Medium",
                  estimate: "30 min", seconds: 1800, tags: ["winter"], packs: ["Winter Reading"]),
        Challenge(id: "new-year-1", category: "Pages",
                  title: "Start the year with 50 pages", difficulty: "Hard",
                  estimate: "50 pages", pages: 50, tags: ["new-year", "goals"], packs: ["New Year"]),
    ]

    static let packs: [ChallengePack] = [
        .init(name: "Summer Reading", icon: "☀️", description: "Quiet pages in the summer."),
        .init(name: "Winter Reading", icon: "❄️", description: "Cozy reading for colder days."),
        .init(name: "New Year", icon: "✨", description: "Begin a new reading habit."),
        .init(name: "Quick Challenges", icon: "⚡", description: "Short, 5–20 minute activities for any moment."),
        .init(name: "Weekend Challenges", icon: "📅", description: "Longer reading activities for your free time."),
        .init(name: "Genre Explorer", icon: "🔮", description: "Discover directions you have not tried before."),
        .init(name: "Classic Reading", icon: "📜", description: "Explore great stories that stand the test of time."),
        .init(name: "Reading Habit", icon: "🍒", description: "Small, repeatable daily reading activities."),
        .init(name: "Surprise Challenges", icon: "🎲", description: "An unexpected invitation to read."),
    ]

    static func packChallenges(_ name: String) -> [Challenge] {
        if name == "Surprise Challenges" { return all }
        if name == "Quick Challenges" {
            return all.filter { $0.packs.contains(name) && ($0.seconds == nil || $0.seconds! <= 1200) }
        }
        return all.filter { $0.packs.contains(name) }
    }

    static func generate(category: String? = nil, pack: String? = nil) -> Challenge {
        let pool: [Challenge]
        if let pack { pool = packChallenges(pack) }
        else if let category { pool = all.filter { $0.category == category } }
        else { pool = all }
        let source = pool.isEmpty ? all : pool
        return source.randomElement() ?? all[0]
    }
}
