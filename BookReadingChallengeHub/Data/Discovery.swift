import Foundation

// Ported from src/data/discovery.ts — discovery genres + random criteria.
struct Genre: Identifiable, Equatable {
    let name: String
    let description: String
    var id: String { name }
}

let genres: [Genre] = [
    Genre(name: "Fantasy", description: "Magic, imagined worlds, and extraordinary adventures."),
    Genre(name: "Mystery", description: "Puzzles, hidden clues, and satisfying revelations."),
    Genre(name: "Thriller", description: "Suspenseful stories with high stakes and unexpected turns."),
    Genre(name: "Romance", description: "Stories of connection, relationships, and love."),
    Genre(name: "Sci-Fi", description: "Explore possible futures, science, and distant worlds."),
    Genre(name: "Historical", description: "Richly detailed stories set in vivid historical settings."),
    Genre(name: "Biography", description: "Discover remarkable lives and real experiences."),
    Genre(name: "Classic Lit", description: "Enduring stories that have inspired generations."),
    Genre(name: "Horror", description: "Unsettling tales full of mystery and the unknown."),
    Genre(name: "Adventure", description: "Bold journeys, discoveries, and daring escapes."),
    Genre(name: "Travel", description: "Explore places, cultures, and journeys around the world."),
    Genre(name: "Philosophy", description: "Fresh perspectives on life, ideas, and human experience."),
    Genre(name: "Humor", description: "Witty observations and stories to make you smile."),
    Genre(name: "Science", description: "Discover how our world and universe work."),
    Genre(name: "Contemporary", description: "Stories about the complexities of modern life."),
    Genre(name: "History", description: "Real events and people that shaped our world."),
]

enum DiscoveryCriteria {
    static let length = ["Short (under 200 pages)", "Medium (200–400 pages)", "Long (400+ pages)"]
    static let era = ["Before 1900", "1900–1950", "1950–2000", "2000–2020", "Modern (2020+)"]
    static let mood = ["Relaxing", "Dark", "Mysterious", "Adventurous", "Emotional",
                       "Funny", "Serious", "Atmospheric", "Fast-Paced"]
    static let setting = ["Big City", "Small Town", "Nature & Wilderness", "Sea", "Mountains",
                          "Historical City", "Remote Location", "Imaginary World"]
}

func genre(named name: String?) -> Genre? {
    guard let name else { return nil }
    return genres.first { $0.name == name }
}
