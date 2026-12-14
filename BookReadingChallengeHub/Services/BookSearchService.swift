import Foundation

// Ported from src/services/books.ts — Open Library search.
struct SearchBook: Identifiable, Decodable {
    let key: String
    let title: String
    let authorName: [String]?
    let coverID: Int?
    let pagesMedian: Int?
    let firstPublishYear: Int?

    var id: String { key }

    enum CodingKeys: String, CodingKey {
        case key, title
        case authorName = "author_name"
        case coverID = "cover_i"
        case pagesMedian = "number_of_pages_median"
        case firstPublishYear = "first_publish_year"
    }

    var coverURL: URL? {
        guard let coverID else { return nil }
        return URL(string: "https://covers.openlibrary.org/b/id/\(coverID)-M.jpg")
    }
}

enum BookSearchError: LocalizedError {
    case unavailable
    var errorDescription: String? { "Book search is unavailable. Please try again." }
}

enum BookSearchService {
    private struct Response: Decodable { let docs: [SearchBook] }

    static func search(query: String, language: String = "") async throws -> [SearchBook] {
        var components = URLComponents(string: "https://openlibrary.org/search.json")!
        var items = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "limit", value: "12"),
            URLQueryItem(name: "fields",
                         value: "key,title,author_name,cover_i,number_of_pages_median,first_publish_year"),
        ]
        if !language.isEmpty { items.append(URLQueryItem(name: "lang", value: language)) }
        components.queryItems = items

        var request = URLRequest(url: components.url!)
        request.timeoutInterval = 15

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200 ..< 300).contains(http.statusCode) else {
            throw BookSearchError.unavailable
        }
        let decoded = try JSONDecoder().decode(Response.self, from: data)
        return decoded.docs.filter { !$0.key.isEmpty && !$0.title.isEmpty }
    }
}
