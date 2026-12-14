import Foundation

/// Root persisted state. Mirrors `stateSchema` / `State` in src/storage/model.ts.
struct AppData: Codable, Equatable {
    var schemaVersion: Int
    var onboarded: Bool
    var books: [Book]
    var currentBookId: String?
    var readerPositions: [String: Int]
    var readerFontSize: Int
    var history: [Completion]
    var archive: [String: DaySummary]
    var timers: [String: TimerRecord]
    var calculator: CalculatorDraft
    var activeChallenge: String?
    var challengeBookId: String?
    var challengeStartPage: Int
    var discovery: Discovery?
    var discoveries: [Discovery]
    var favorites: [String]
    var customChallenges: [CustomChallenge]
    var goals: [Goal]
    var plans: [String: ReadingPlan]
    var settings: Settings

    init() {
        schemaVersion = 2
        onboarded = false
        books = []
        currentBookId = nil
        readerPositions = [:]
        readerFontSize = 20
        history = []
        archive = [:]
        timers = [:]
        calculator = .empty
        activeChallenge = nil
        challengeBookId = nil
        challengeStartPage = 0
        discovery = nil
        discoveries = []
        favorites = []
        customChallenges = []
        goals = []
        plans = [:]
        settings = .defaults
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = 2
        onboarded = c.value(.onboarded, false)
        books = c.value(.books, [])
        currentBookId = c.optional(.currentBookId)
        readerPositions = c.value(.readerPositions, [:])
        readerFontSize = clampInt(c.value(.readerFontSize, 20), 14 ... 32)
        history = c.value(.history, [])
        archive = c.value(.archive, [:])
        timers = c.value(.timers, [:])
        calculator = c.value(.calculator, .empty)
        activeChallenge = c.optional(.activeChallenge)
        challengeBookId = c.optional(.challengeBookId)
        challengeStartPage = clampInt(c.value(.challengeStartPage, 0), integerRange)
        discovery = c.optional(.discovery)
        discoveries = c.value(.discoveries, [])
        favorites = c.value(.favorites, [])
        customChallenges = c.value(.customChallenges, [])
        goals = c.value(.goals, [])
        plans = c.value(.plans, [:])
        settings = c.value(.settings, .defaults)
    }

    static func defaults() -> AppData { AppData() }
}
