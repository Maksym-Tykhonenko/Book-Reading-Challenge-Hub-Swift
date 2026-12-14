import SwiftUI

/// Ported from src/screens/BooksScreen.tsx.
struct BooksView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(AppStore.self) private var store
    @Environment(Navigator.self) private var nav

    @State private var collection = false
    @State private var adding = false
    @State private var search = false
    @State private var editing: Book?

    // Form fields
    @State private var title = ""
    @State private var author = ""
    @State private var totalText = ""
    @State private var currentText = "0"
    @State private var status: BookStatus = .reading
    @State private var error = ""

    @State private var filter: BookStatus = .reading
    @State private var bookToDelete: Book?

    private let shelves: [(BookStatus, String)] = [
        (.reading, "Reading"), (.wishlist, "Want to read"), (.finished, "Finished"),
    ]

    var body: some View {
        if collection {
            collectionView
        } else if adding {
            formView
        } else {
            listView
        }
    }

    // MARK: - Collection

    private var collectionView: some View {
        Screen(transitionKey: "collection") {
            BackButton(title: "My shelves") { collection = false }
            Text(loc.t("Explore library")).folioTitle()
            LibraryCollectionView()
        }
    }

    // MARK: - Add / edit form

    private var formView: some View {
        Screen(transitionKey: "form") {
            BackButton { adding = false }
            Text(loc.t(editing != nil ? "Edit book" : "Add book")).folioTitle()
            FolioTextField(text: $title, placeholder: "Title", maxLength: 300)
            FolioTextField(text: $author, placeholder: "Author", maxLength: 300)
            FolioTextField(text: $totalText, placeholder: "Total pages", keyboard: .numberPad,
                           editable: !(editing?.builtInId != nil), maxLength: 6)
            FolioTextField(text: $currentText, placeholder: "Current page", keyboard: .numberPad, maxLength: 6)
            FlowRow {
                ForEach(shelves, id: \.0) { key, label in
                    Chip(title: label, selected: status == key) { status = key }
                }
            }
            if !error.isEmpty {
                Text(loc.t(error)).folioBody()
            }
            FolioButton(title: "Save book") { saveForm() }
        }
    }

    // MARK: - List

    private var listView: some View {
        Screen(transitionKey: "books") {
            Header(title: "My Books", subtitle: "Your reading, one book at a time.", pose: .reading)
            DailyInspiration()
            FolioButton(title: "Reading speed", variant: .secondary) { nav.push(.readingSpeed) }
            FolioButton(title: "Explore library · 20 stories + 20 websites", variant: .secondary) {
                collection = true
            }
            FolioButton(title: "Add book") { edit(nil) }
            FolioButton(title: search ? "Hide catalog" : "Search catalog", variant: .secondary) {
                search.toggle()
            }
            if search { BookSearchView() }

            FlowRow {
                ForEach(shelves, id: \.0) { key, label in
                    let count = store.state.books.filter { $0.status == key }.count
                    Chip(title: "\(loc.t(label)) (\(count))", selected: filter == key) { filter = key }
                }
            }

            if !store.state.books.contains(where: { $0.status == filter }) {
                Text(loc.t("This shelf is empty. Add your first book.")).folioBody()
            }

            ForEach(store.state.books.filter { $0.status == filter }) { book in
                bookCard(book)
            }
        }
        .alert(loc.t("Delete book?"), isPresented: Binding(
            get: { bookToDelete != nil },
            set: { if !$0 { bookToDelete = nil } }
        )) {
            Button(loc.t("Cancel"), role: .cancel) { bookToDelete = nil }
            Button(loc.t("Delete"), role: .destructive) {
                if let book = bookToDelete { delete(book) }
                bookToDelete = nil
            }
        } message: {
            Text(loc.t("Session history will be kept."))
        }
    }

    @ViewBuilder
    private func bookCard(_ book: Book) -> some View {
        let pct = book.total > 0 ? Int((Double(book.current) / Double(book.total) * 100).rounded()) : 0
        VStack(alignment: .leading, spacing: 12) {
            if let cover = book.cover, let url = URL(string: cover) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFit()
                } placeholder: {
                    Rectangle().fill(theme.colors.raised)
                }
                .frame(width: 80, height: 120)
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            Text(book.title).folioHeading()
            Text(book.author).folioBody()
            Text("\(book.current) / \(book.total > 0 ? String(book.total) : "—") \(loc.t("pages ·"))\(pct)%")
                .folioBody()
            ProgressBar(fraction: book.total > 0 ? Double(book.current) / Double(book.total) : 0)

            if book.status != .finished {
                let isCurrent = store.state.currentBookId == book.id
                FolioButton(title: isCurrent ? "Current book" : "Read this book", disabled: isCurrent) {
                    readThis(book)
                }
            }
            if let builtInId = book.builtInId {
                FolioButton(title: "Open book") {
                    store.update { selectBook($0, book.id) }
                    nav.push(.reader(bookId: builtInId))
                }
            }
            FolioButton(title: "Edit book", variant: .secondary) { edit(book) }
            FolioButton(title: "Delete book", variant: .subtle) { bookToDelete = book }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    // MARK: - Actions

    private func edit(_ book: Book?) {
        editing = book
        adding = true
        title = book?.title ?? ""
        author = book?.author ?? ""
        totalText = book.map { String($0.total) } ?? ""
        currentText = book.map { String($0.current) } ?? "0"
        status = book?.status ?? .reading
        error = ""
    }

    private func saveForm() {
        let pages = Int(totalText) ?? -1
        let page = Int(currentText) ?? -1
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty,
              !totalText.trimmingCharacters(in: .whitespaces).isEmpty,
              !currentText.trimmingCharacters(in: .whitespaces).isEmpty,
              pages >= 1, pages <= 100_000, page >= 0, page <= pages else {
            error = "Enter a title, 1–100,000 total pages and a valid current page."
            return
        }
        var book = editing ?? Book(id: "book-\(Int(Date().timeIntervalSince1970 * 1000))",
                                   title: "", total: 0, current: 0, status: .reading)
        book.title = title.trimmingCharacters(in: .whitespaces)
        book.author = author.trimmingCharacters(in: .whitespaces)
        book.total = pages
        book.current = status == .finished ? pages : page
        book.status = page == pages ? .finished : status
        let saved = book
        store.update { v in
            let next = (try? saveBook(v, saved)) ?? v
            return (v.currentBookId == nil && saved.status == .reading) ? selectBook(next, saved.id) : next
        }
        adding = false
        filter = book.status
    }

    private func readThis(_ book: Book) {
        if book.total == 0 { edit(book); return }
        var updated = book
        updated.status = .reading
        store.update { v in
            let next = (try? saveBook(v, updated)) ?? v
            return selectBook(next, book.id)
        }
        filter = .reading
    }

    private func delete(_ book: Book) {
        store.update { v in
            var next = v
            next.books.removeAll { $0.id == book.id }
            return selectBook(next, v.currentBookId == book.id ? nil : v.currentBookId)
        }
    }
}

/// Thin gold progress bar used on book cards.
struct ProgressBar: View {
    @Environment(ThemeManager.self) private var theme
    let fraction: Double
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4).fill(theme.colors.border)
                RoundedRectangle(cornerRadius: 4).fill(theme.colors.gold)
                    .frame(width: geo.size.width * max(0, min(1, fraction)))
            }
        }
        .frame(height: 8)
    }
}
