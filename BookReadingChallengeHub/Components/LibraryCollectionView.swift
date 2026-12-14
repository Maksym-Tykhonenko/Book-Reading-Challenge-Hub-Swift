import SwiftUI

/// Ported from src/components/LibraryCollection.tsx — offline stories + reading sites.
struct LibraryCollectionView: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc
    @Environment(AppStore.self) private var store
    @Environment(Navigator.self) private var nav
    @Environment(\.openURL) private var openURL

    private enum Section { case offline, online }
    @State private var section: Section = .offline
    @State private var query = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            FlowRow {
                Chip(title: "20 offline stories", selected: section == .offline) { section = .offline }
                Chip(title: "20 reading websites", selected: section == .online) { section = .online }
            }
            FolioTextField(text: $query, placeholder: "Search collection")
            Text(loc.t(section == .offline
                ? "Complete English short stories, available without an internet connection."
                : "External websites open in your browser and require internet. Availability and terms vary by site."))
                .folioBody()

            if section == .offline {
                ForEach(Array(offlineMatches.enumerated()), id: \.element.id) { index, book in
                    offlineCard(book, index: index)
                }
            } else {
                ForEach(onlineMatches) { site in
                    siteCard(site)
                }
            }
        }
    }

    private var offlineMatches: [OfflineBook] {
        let q = query.lowercased()
        guard !q.isEmpty else { return OfflineLibrary.books }
        return OfflineLibrary.books.filter {
            "\($0.title) \($0.author) \($0.genre)".lowercased().contains(q)
        }
    }

    private var onlineMatches: [ReadingSite] {
        let q = query.lowercased()
        guard !q.isEmpty else { return readingSites }
        return readingSites.filter { "\($0.name) \($0.category)".lowercased().contains(q) }
    }

    @ViewBuilder
    private func offlineCard(_ book: OfflineBook, index: Int) -> some View {
        let saved = store.state.books.first { $0.builtInId == book.id }
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("\(loc.t(book.genre)) · English").folioLabel()
                Text(book.title).folioTitle()
                Text(book.author).folioBody()
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(index % 2 == 0 ? theme.colors.raised : theme.colors.card)
            .overlay(Rectangle().fill(theme.colors.gold).frame(width: 5), alignment: .leading)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            Text(loc.t(book.description)).folioBody()
            Text("~\(book.minutes) \(loc.t("min")) · \(book.pages.count) \(loc.t("reading pages"))").folioLabel()
            if let saved {
                Text("\(saved.current)/\(saved.total) \(loc.t("pages read"))").folioBody()
            }
            FolioButton(title: saved != nil ? "Continue reading" : "Read offline") {
                openOffline(book)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    @ViewBuilder
    private func siteCard(_ site: ReadingSite) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(site.name).folioHeading()
            Text(loc.t(site.category)).folioLabel()
            Text(loc.t(site.description)).folioBody()
            Text(site.host).folioLabel()
            FolioButton(title: "Open website ↗", variant: .secondary) {
                if let url = URL(string: site.url) { openURL(url) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .folioCard()
    }

    private func openOffline(_ book: OfflineBook) {
        store.update { state in
            let exists = state.books.first { $0.builtInId == book.id }
            var next = state
            if exists == nil {
                next.books.append(Book(
                    id: "offline-\(book.id)",
                    title: book.title,
                    author: book.author,
                    total: book.pages.count,
                    current: 0,
                    status: .reading,
                    source: book.source,
                    builtInId: book.id
                ))
            }
            return selectBook(next, exists?.id ?? "offline-\(book.id)")
        }
        nav.push(.reader(bookId: book.id))
    }
}
