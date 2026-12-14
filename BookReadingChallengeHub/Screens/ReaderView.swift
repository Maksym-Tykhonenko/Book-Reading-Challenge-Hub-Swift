import SwiftUI

/// Full port of src/screens/ReaderScreen.tsx — offline paged reader with
/// time tracking that records a reading session into history + the library book.
struct ReaderView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(AppStore.self) private var store
    @Environment(Navigator.self) private var nav
    @Environment(\.layout) private var layout
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    let bookId: String

    @State private var sessionId = ""
    @State private var began: Date?
    @State private var accumulatedMs: Double = 0

    private var story: OfflineBook? { OfflineLibrary.book(id: bookId) }
    /// Library book id (if this offline book was added to the user's library).
    private var libraryBookId: String? {
        store.state.books.first { $0.builtInId == bookId }?.id
    }

    private var page: Int {
        guard let story else { return 0 }
        let saved = store.state.readerPositions[bookId] ?? 0
        return min(saved, max(0, story.pages.count - 1))
    }

    var body: some View {
        Group {
            if let story {
                reader(story)
            } else {
                Screen { Text(loc.t("Book not found")).folioBody() }
            }
        }
        .onAppear {
            if sessionId.isEmpty {
                sessionId = "reader-\(Int(Date().timeIntervalSince1970 * 1000))-\(bookId)"
            }
            began = Date()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                began = Date()
            } else {
                record()
            }
        }
        .onDisappear { record() }
    }

    @ViewBuilder private func reader(_ story: OfflineBook) -> some View {
        let fontSize = CGFloat(store.state.readerFontSize)
        let last = story.pages.count - 1
        VStack(spacing: 0) {
            // Fixed header
            VStack(alignment: .leading, spacing: 8) {
                BackButton { nav.pop() }
                Text(story.title).folioHeading()
                Text("\(story.author) · English").folioBody()
                FlowRow {
                    Chip(title: "A−") { adjustFont(-2) }
                    Chip(title: "A+") { adjustFont(2) }
                    Chip(title: "\(loc.t("Page")) \(page + 1)/\(story.pages.count)")
                    Chip(title: "Read with timer") {
                        record()
                        nav.pop()
                        nav.select(.sessions)
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider().overlay(theme.colors.border)

            // Scrollable page body (.id(page) resets scroll to top on page change)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    Text(story.pages.indices.contains(page) ? story.pages[page] : "")
                        .font(.system(size: fontSize))
                        .lineSpacing(fontSize * 0.6)
                        .foregroundStyle(theme.colors.text)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if page == last {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(loc.t("Source & rights")).folioLabel()
                            Text(story.rights).folioBody()
                            FolioButton(title: "View original source", variant: .secondary) {
                                if let url = URL(string: story.source) { openURL(url) }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .folioCard()
                    }
                }
                .padding(20)
                .frame(maxWidth: 720, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .id(page)

            Divider().overlay(theme.colors.border)

            // Fixed footer
            VStack(alignment: .leading, spacing: 8) {
                Text(loc.t("Logical pages: approximately 250 words. Progress is saved when you mark a page read."))
                    .folioLabel()
                HStack(spacing: 12) {
                    FolioButton(title: "Previous", variant: .secondary, disabled: page == 0) {
                        move(to: page - 1)
                    }
                    .frame(maxWidth: .infinity)
                    FolioButton(title: page == last ? "Finish book" : "Read page · Next") {
                        record(through: page + 1)
                        if page < last { move(to: page + 1) } else { nav.pop() }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Logic

    private func adjustFont(_ delta: Int) {
        store.update { var s = $0; s.readerFontSize = min(32, max(14, s.readerFontSize + delta)); return s }
    }

    private func move(to target: Int) {
        guard let story else { return }
        store.update { var s = $0; s.readerPositions[story.id] = target; return s }
    }

    private func record(through: Int? = nil) {
        guard let story else { return }
        if let began {
            accumulatedMs += Date().timeIntervalSince(began) * 1000
            self.began = Date()
        }
        let seconds = Double(Int(accumulatedMs / 1000))
        if through == nil && seconds < 5 { return }
        guard let libId = libraryBookId else { return }

        store.update { value in
            guard let book = value.books.first(where: { $0.id == libId }) else { return value }
            let previous = value.history.first { $0.id == sessionId }
            let current = through == nil
                ? book.current
                : max(book.current, min(through!, book.total))
            let pages = (previous?.pages ?? 0) + current - book.current
            let entry = Completion(
                id: sessionId, kind: .session, title: story.title, seconds: seconds,
                date: ISO8601.string(), bookId: libId,
                startPage: previous?.startPage ?? book.current,
                endPage: current, pages: pages, journaled: true)

            var next = value
            if previous != nil {
                next.history = next.history.map { $0.id == entry.id ? entry : $0 }
            } else {
                next.history.append(entry)
            }
            var updatedBook = book
            updatedBook.current = current
            updatedBook.status = current == book.total ? .finished : .reading
            return (try? saveBook(next, updatedBook)) ?? next
        }
    }
}
