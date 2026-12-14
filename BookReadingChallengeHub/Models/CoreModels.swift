import Foundation

// Ported from src/storage/model.ts. ISO-8601 datetimes are kept as String so
// the on-disk JSON stays byte-compatible with the React Native backup format.

struct Book: Codable, Identifiable, Equatable {
    var id: String
    var title: String
    var author: String
    var total: Int
    var current: Int
    var status: BookStatus
    var cover: String?
    var source: String?
    var builtInId: String?
    var finishedAt: String?

    init(id: String, title: String, author: String = "", total: Int, current: Int,
         status: BookStatus, cover: String? = nil, source: String? = nil,
         builtInId: String? = nil, finishedAt: String? = nil) {
        self.id = id
        self.title = title
        self.author = author
        self.total = total
        self.current = current
        self.status = status
        self.cover = cover
        self.source = source
        self.builtInId = builtInId
        self.finishedAt = finishedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = c.value(.title, "").trimmingCharacters(in: .whitespacesAndNewlines)
        author = c.value(.author, "")
        total = clampInt(c.value(.total, 0), integerRange)
        current = clampInt(c.value(.current, 0), integerRange)
        status = c.value(.status, .reading)
        cover = c.optional(.cover)
        source = c.optional(.source)
        builtInId = c.optional(.builtInId)
        finishedAt = c.optional(.finishedAt)
    }
}

struct Completion: Codable, Identifiable, Equatable {
    var id: String
    var kind: CompletionKind
    var title: String
    var seconds: Double
    var date: String
    var bookId: String?
    var startPage: Int?
    var endPage: Int?
    var pages: Int?
    var note: String?
    var rating: Int?
    var challengeId: String?
    var journaled: Bool?

    init(id: String, kind: CompletionKind, title: String, seconds: Double,
         date: String, bookId: String? = nil, startPage: Int? = nil,
         endPage: Int? = nil, pages: Int? = nil, note: String? = nil,
         rating: Int? = nil, challengeId: String? = nil, journaled: Bool? = nil) {
        self.id = id
        self.kind = kind
        self.title = title
        self.seconds = seconds
        self.date = date
        self.bookId = bookId
        self.startPage = startPage
        self.endPage = endPage
        self.pages = pages
        self.note = note
        self.rating = rating
        self.challengeId = challengeId
        self.journaled = journaled
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        kind = try c.decode(CompletionKind.self, forKey: .kind)
        title = try c.decode(String.self, forKey: .title)
        seconds = max(0, c.value(.seconds, 0))
        date = try c.decode(String.self, forKey: .date)
        bookId = c.optional(.bookId)
        startPage = c.optional(.startPage)
        endPage = c.optional(.endPage)
        pages = c.optional(.pages)
        note = c.optional(.note)
        rating = c.optional(.rating)
        challengeId = c.optional(.challengeId)
        journaled = c.optional(.journaled)
    }
}

struct TimerRecord: Codable, Identifiable, Equatable {
    var id: String
    var duration: Double
    var remaining: Double
    var deadline: Double?
    var phase: String?
    var bookId: String?
    var startPage: Int?
    var pomodoro: Bool?
    var nextBreak: Double?
}

struct Discovery: Codable, Equatable, Hashable {
    var genre: String
    var length: String?
    var era: String?
    var mood: String?
    var setting: String?
}

struct DaySummary: Codable, Equatable {
    var seconds: Double
    var pages: Double
    var sessions: Double
    var challenges: Double
    var breaks: Double

    static let empty = DaySummary(seconds: 0, pages: 0, sessions: 0, challenges: 0, breaks: 0)
}

struct Goal: Codable, Identifiable, Equatable {
    var id: String
    var title: String
    var metric: GoalMetric
    var target: Double
    var start: String
    var end: String
}

struct CustomChallenge: Codable, Identifiable, Equatable {
    var id: String
    var title: String
    var category: String
    var difficulty: Difficulty
    var estimate: String
    var packs: [String]
    var seconds: Double?
    var pages: Int?
    var tags: [String]?
}

struct PlanDayEntry: Codable, Equatable {
    var day: Int
    var pages: Int
    var from: Int
    var to: Int
}

struct ReadingPlan: Codable, Equatable {
    var created: String
    var days: [PlanDayEntry]
    var done: [Int]
    var deadline: String?
}

struct CalculatorDraft: Codable, Equatable {
    var total: String
    var current: String
    var mode: CalcMode
    var amount: String
    var speed: Double

    static let empty = CalculatorDraft(total: "", current: "", mode: .pages, amount: "20", speed: 2)

    init(total: String = "", current: String = "", mode: CalcMode = .pages,
         amount: String = "20", speed: Double = 2) {
        self.total = total
        self.current = current
        self.mode = mode
        self.amount = amount
        self.speed = speed
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        total = c.value(.total, "")
        current = c.value(.current, "")
        mode = c.value(.mode, .pages)
        amount = c.value(.amount, "20")
        speed = max(0.0001, c.value(.speed, 2))
    }
}

struct Settings: Codable, Equatable {
    var language: AppLanguage
    var theme: AppTheme
    var dailyMinutes: Int
    var dailyPages: Int
    var reminderEnabled: Bool
    var reminderTime: String
    var timerNotifications: Bool
    var sound: Bool
    var vibration: Bool
    var voiceGuidance: Bool
    var breakMinutes: Int
    var breakEvery: Int
    var genres: [String]

    static let defaults = Settings()

    init(language: AppLanguage = .en, theme: AppTheme = .dark, dailyMinutes: Int = 20,
         dailyPages: Int = 10, reminderEnabled: Bool = false, reminderTime: String = "20:00",
         timerNotifications: Bool = false, sound: Bool = true, vibration: Bool = true,
         voiceGuidance: Bool = false, breakMinutes: Int = 2, breakEvery: Int = 0,
         genres: [String] = []) {
        self.language = language
        self.theme = theme
        self.dailyMinutes = dailyMinutes
        self.dailyPages = dailyPages
        self.reminderEnabled = reminderEnabled
        self.reminderTime = reminderTime
        self.timerNotifications = timerNotifications
        self.sound = sound
        self.vibration = vibration
        self.voiceGuidance = voiceGuidance
        self.breakMinutes = breakMinutes
        self.breakEvery = breakEvery
        self.genres = genres
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        language = c.value(.language, .en)
        theme = c.value(.theme, .dark)
        dailyMinutes = clampInt(c.value(.dailyMinutes, 20), 1 ... 1440)
        dailyPages = clampInt(c.value(.dailyPages, 10), integerRange)
        reminderEnabled = c.value(.reminderEnabled, false)
        let time = c.value(.reminderTime, "20:00")
        reminderTime = Settings.validTime(time) ? time : "20:00"
        timerNotifications = c.value(.timerNotifications, false)
        sound = c.value(.sound, true)
        vibration = c.value(.vibration, true)
        voiceGuidance = c.value(.voiceGuidance, false)
        breakMinutes = clampInt(c.value(.breakMinutes, 2), 1 ... 30)
        breakEvery = clampInt(c.value(.breakEvery, 0), 0 ... 120)
        genres = c.value(.genres, [])
    }

    static func validTime(_ s: String) -> Bool {
        s.range(of: "^([01]\\d|2[0-3]):[0-5]\\d$", options: .regularExpression) != nil
    }
}
