import Foundation

// Ported from src/storage/model.ts enums.

enum BookStatus: String, Codable, CaseIterable, Equatable {
    case reading
    case wishlist
    case finished
}

enum CompletionKind: String, Codable, Equatable {
    case session
    case challenge
    case breakTime = "break"
}

enum AppLanguage: String, Codable, CaseIterable, Equatable {
    case en
    case uk
    case ru
}

enum AppTheme: String, Codable, CaseIterable, Equatable {
    case dark
    case light
    case system
}

enum Difficulty: String, Codable, CaseIterable, Equatable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"
}

enum GoalMetric: String, Codable, Equatable {
    case pages
    case minutes
    case books
}

enum CalcMode: String, Codable, Equatable {
    case pages
    case days
}
