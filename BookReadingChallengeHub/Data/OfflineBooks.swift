import Foundation

// Ported from src/data/offlineBooks.ts + offlineBookTexts.json.
struct OfflineBook: Codable, Identifiable {
    let id: String
    let title: String
    let author: String
    let genre: String
    let description: String
    let language: String
    let wordCount: Int
    let source: String
    let sourceTitle: String
    let revision: Int
    let rights: String
    let paragraphs: [String]

    var minutes: Int { Int(ceil(Double(wordCount) / 200)) }
    var pages: [String] { OfflineLibrary.pages(for: id) }
}

enum OfflineLibrary {
    static let books: [OfflineBook] = {
        guard let url = Bundle.main.url(forResource: "offlineBookTexts", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([OfflineBook].self, from: data) else {
            return []
        }
        return decoded
    }()

    private static let pagesByID: [String: [String]] = {
        var map: [String: [String]] = [:]
        for book in books { map[book.id] = readingPages(book.paragraphs) }
        return map
    }()

    static func pages(for id: String) -> [String] { pagesByID[id] ?? [] }

    static func book(id: String) -> OfflineBook? { books.first { $0.id == id } }
}
