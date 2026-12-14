import SwiftUI

/// Ported from src/components/Journal.tsx — post-session reading journal.
struct JournalView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(AppStore.self) private var store

    let id: String
    var onDone: (() -> Void)?

    @State private var page = ""
    @State private var note = ""
    @State private var rating: Int?
    @State private var error = ""

    private var entry: Completion? { store.state.history.first { $0.id == id } }
    private var book: Book? {
        guard let entry else { return nil }
        return store.state.books.first { $0.id == entry.bookId }
    }

    var body: some View {
        if let entry, entry.journaled != true {
            VStack(alignment: .leading, spacing: 12) {
                Text(loc.t("Reading journal")).folioHeading()
                if let book {
                    Text("\(book.title) · \(book.current) / \(book.total)").folioBody()
                    FolioTextField(text: $page, placeholder: "Page reached (optional)",
                                   keyboard: .numberPad, maxLength: 6)
                }
                FolioTextField(text: $note, placeholder: "A thought to remember…", maxLength: 2000)
                FlowRow {
                    ForEach(1 ... 5, id: \.self) { n in
                        Chip(title: "\(n) ★", selected: rating == n) { rating = n }
                    }
                }
                if !error.isEmpty {
                    Text(loc.t(error)).folioBody().foregroundStyle(theme.colors.gold)
                }
                FolioButton(title: "Save journal") { save() }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .folioCard()
        }
    }

    private func save() {
        let endPage = page.trimmingCharacters(in: .whitespaces).isEmpty ? nil : Int(page)
        do {
            _ = try journal(store.state, id: id, endPage: endPage, note: note, rating: rating)
            store.update { (try? journal($0, id: id, endPage: endPage, note: note, rating: rating)) ?? $0 }
            onDone?()
        } catch let AppDataError.message(message) {
            error = message
        } catch {
            self.error = "Could not save journal"
        }
    }
}
