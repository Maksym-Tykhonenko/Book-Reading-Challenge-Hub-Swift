import Foundation

// Pure state transforms ported from src/storage/model.ts.

enum AppDataError: LocalizedError {
    case message(String)
    var errorDescription: String? {
        switch self { case .message(let m): return m }
    }
}

let HISTORY_LIMIT = 2000

func localDay(fromISO iso: String) -> String {
    localDay(ISO8601.date(from: iso) ?? Date())
}

func addToDay(_ day: DaySummary, _ entry: Completion) -> DaySummary {
    DaySummary(
        seconds: day.seconds + (entry.kind == .breakTime ? 0 : entry.seconds),
        pages: day.pages + Double(entry.pages ?? 0),
        sessions: day.sessions + (entry.kind == .session ? 1 : 0),
        challenges: day.challenges + (entry.kind == .challenge ? 1 : 0),
        breaks: day.breaks + (entry.kind == .breakTime ? 1 : 0)
    )
}

func compactHistory(_ state: AppData) -> AppData {
    guard state.history.count > HISTORY_LIMIT else { return state }
    var next = state
    var archive = state.archive
    for entry in state.history.dropLast(HISTORY_LIMIT) {
        let day = localDay(fromISO: entry.date)
        archive[day] = addToDay(archive[day] ?? .empty, entry)
    }
    next.archive = archive
    next.history = Array(state.history.suffix(HISTORY_LIMIT))
    return next
}

func migrate(_ data: Data) throws -> AppData {
    let object = try? JSONSerialization.jsonObject(with: data)
    guard let dict = object as? [String: Any] else {
        throw AppDataError.message("Invalid backup")
    }
    if let raw = dict["schemaVersion"] {
        let version = (raw as? NSNumber)?.intValue
        if version != 1 && version != 2 {
            throw AppDataError.message("Unsupported data version")
        }
    }
    let decoder = JSONDecoder()
    guard var parsed = try? decoder.decode(AppData.self, from: data) else {
        throw AppDataError.message("Invalid backup")
    }
    if Set(parsed.books.map(\.id)).count != parsed.books.count ||
        Set(parsed.history.map(\.id)).count != parsed.history.count {
        throw AppDataError.message("Duplicate IDs")
    }
    if !parsed.books.contains(where: { $0.id == parsed.currentBookId }) {
        parsed.currentBookId = nil
    }
    return compactHistory(parsed)
}

func selectBook(_ state: AppData, _ id: String?) -> AppData {
    var next = state
    let book = state.books.first { $0.id == id }
    next.currentBookId = book?.id
    if let book {
        next.calculator.total = String(book.total)
        next.calculator.current = String(book.current)
    }
    return next
}

private func validateBook(_ book: Book) throws {
    let title = book.title.trimmingCharacters(in: .whitespacesAndNewlines)
    guard (1 ... 300).contains(title.count),
          integerRange.contains(book.total),
          integerRange.contains(book.current),
          book.current <= book.total else {
        throw AppDataError.message("Current page exceeds total pages")
    }
    if let cover = book.cover, cover.range(
        of: "^https://covers\\.openlibrary\\.org/", options: .regularExpression) == nil {
        throw AppDataError.message("Invalid cover URL")
    }
}

func saveBook(_ state: AppData, _ book: Book) throws -> AppData {
    try validateBook(book)
    var value = book
    value.finishedAt = book.status == .finished
        ? (book.finishedAt ?? ISO8601.string())
        : nil
    var next = state
    if next.books.contains(where: { $0.id == value.id }) {
        next.books = next.books.map { $0.id == value.id ? value : $0 }
    } else {
        next.books.append(value)
    }
    return selectBook(next, next.currentBookId)
}

func journal(_ state: AppData, id: String, endPage: Int?, note: String, rating: Int?) throws -> AppData {
    guard let entry = state.history.first(where: { $0.id == id }), entry.journaled != true else {
        return state
    }
    let book = state.books.first { $0.id == entry.bookId }
    if let endPage {
        guard let book,
              endPage >= (entry.startPage ?? 0),
              endPage >= book.current,
              endPage <= book.total else {
            throw AppDataError.message("Enter a page between the current page and the final page.")
        }
    }
    var updated = entry
    updated.endPage = endPage
    updated.pages = endPage == nil ? 0 : endPage! - (entry.startPage ?? 0)
    updated.note = note
    updated.rating = rating
    updated.journaled = true

    var next = state
    next.history = state.history.map { $0.id == id ? updated : $0 }

    if let book, let endPage {
        next.history = next.history.map { h in
            guard h.id == id else { return h }
            var copy = h
            copy.pages = endPage - book.current
            return copy
        }
        var updatedBook = book
        updatedBook.current = endPage
        updatedBook.status = endPage == book.total ? .finished : .reading
        next = try saveBook(next, updatedBook)
    }
    return next
}
