import SwiftUI

/// Ported from src/components/BookSearch.tsx — Open Library catalog search.
struct BookSearchView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(AppStore.self) private var store

    var initialQuery = ""

    @State private var query = ""
    @State private var results: [SearchBook] = []
    @State private var busy = false
    @State private var error = ""
    @State private var searched = false
    @State private var language = ""
    @State private var searchTask: Task<Void, Never>?

    private let languages: [(code: String, label: String)] = [
        ("", "All languages"), ("uk", "Українська"), ("ru", "Русский"), ("en", "English"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(loc.t("Find books · Open Library")).folioHeading()
            FolioTextField(text: $query, placeholder: "Title, author, subject or subgenre", maxLength: 200)

            FlowRow(spacing: 8) {
                ForEach(languages, id: \.code) { lang in
                    Chip(title: lang.label, selected: language == lang.code) { language = lang.code }
                }
            }

            FolioButton(title: busy ? "Searching…" : "Search books", variant: .secondary,
                        disabled: busy || query.trimmingCharacters(in: .whitespaces).count < 2) {
                runSearch()
            }

            if !error.isEmpty {
                Text(loc.t(error)).folioBody()
            }
            if searched && results.isEmpty {
                Text(loc.t("No books found. Try another title or subject.")).folioBody()
            }

            ForEach(results) { book in
                resultCard(book)
            }

            Text(loc.t("Catalog metadata may differ by edition. Searching sends your query to Open Library."))
                .folioLabel()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
        .onAppear { if query.isEmpty { query = initialQuery } }
        .onChange(of: initialQuery) { _, newValue in
            query = newValue
            results = []
            searched = false
            searchTask?.cancel()
            busy = false
        }
        .onDisappear { searchTask?.cancel() }
    }

    @ViewBuilder
    private func resultCard(_ book: SearchBook) -> some View {
        let inLibrary = store.state.books.contains { $0.source == book.key }
        VStack(alignment: .leading, spacing: 12) {
            if let url = book.coverURL {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFit()
                } placeholder: {
                    Rectangle().fill(theme.colors.raised)
                }
                .frame(width: 64, height: 96)
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            Text(book.title).folioHeading()
            Text("\(book.authorName?.joined(separator: ", ") ?? loc.t("Unknown author")) · \(book.firstPublishYear.map(String.init) ?? "—")")
                .folioBody()
            Text(book.pagesMedian != nil
                 ? "\(book.pagesMedian!) \(loc.t("pages (check your edition)"))"
                 : loc.t("Page count unknown — edit in My Books"))
                .folioBody()
            FolioButton(title: inLibrary ? "In your library" : "Add to wishlist",
                        variant: .secondary, disabled: inLibrary) {
                addToWishlist(book)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    private func runSearch() {
        searchTask?.cancel()
        busy = true
        error = ""
        let q = query.trimmingCharacters(in: .whitespaces)
        let lang = language
        searchTask = Task {
            do {
                let books = try await BookSearchService.search(query: q, language: lang)
                if Task.isCancelled { return }
                results = books
                searched = true
            } catch {
                if !Task.isCancelled {
                    self.error = "Search failed or timed out. Check your connection and retry."
                }
            }
            busy = false
        }
    }

    private func addToWishlist(_ book: SearchBook) {
        store.update { state in
            guard !state.books.contains(where: { $0.source == book.key }) else { return state }
            var next = state
            let rand = String(UUID().uuidString.prefix(6)).lowercased()
            let newBook = Book(
                id: "book-\(Int(Date().timeIntervalSince1970 * 1000))-\(rand)",
                title: String(book.title.prefix(300)),
                author: String((book.authorName?.joined(separator: ", ") ?? "").prefix(300)),
                total: min(100_000, max(0, book.pagesMedian ?? 0)),
                current: 0,
                status: .wishlist,
                cover: book.coverURL?.absoluteString,
                source: book.key
            )
            next.books.append(newBook)
            return next
        }
    }
}
