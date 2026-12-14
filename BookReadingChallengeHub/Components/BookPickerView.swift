import SwiftUI

/// Ported from src/components/BookPicker.tsx — current-book selector chips.
struct BookPickerView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(AppStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(loc.t("Current book")).folioLabel()
            CategoryRow {
                Chip(title: "No book", selected: store.state.currentBookId == nil) {
                    store.update { selectBook($0, nil) }
                }
                ForEach(store.state.books.filter { $0.status != .finished }) { book in
                    Chip(title: book.title, selected: book.id == store.state.currentBookId) {
                        store.update { selectBook($0, book.id) }
                    }
                }
            }
            if store.state.books.isEmpty {
                Text(loc.t("Add a book in My Books to track your pages.")).folioBody()
            }
        }
    }
}
