import Foundation

// Ported from src/data/readingSites.ts
struct ReadingSite: Identifiable {
    let name: String
    let url: String
    let description: String
    let category: String
    var id: String { url }

    /// Host shown as a label (url without scheme / path).
    var host: String {
        url.replacingOccurrences(of: "https://", with: "").split(separator: "/").first.map(String.init) ?? url
    }
}

let readingSites: [ReadingSite] = [
    .init(name: "Project Gutenberg", url: "https://www.gutenberg.org/", description: "Free classic ebooks in several formats.", category: "Classics"),
    .init(name: "Standard Ebooks", url: "https://standardebooks.org/", description: "Carefully formatted public-domain ebooks.", category: "Classics"),
    .init(name: "Wikisource", url: "https://en.wikisource.org/", description: "Source texts, stories, poetry and historical works.", category: "Classics"),
    .init(name: "Open Library", url: "https://openlibrary.org/", description: "Book discovery and available borrowing editions. Some features need an account.", category: "Libraries"),
    .init(name: "Internet Archive", url: "https://archive.org/details/texts", description: "Digitized books and historical collections; access varies by item.", category: "Libraries"),
    .init(name: "LibriVox", url: "https://librivox.org/", description: "Public-domain audiobooks read by volunteers.", category: "Audio"),
    .init(name: "Project Gutenberg Australia", url: "https://gutenberg.net.au/", description: "Classics available under Australian copyright terms.", category: "Classics"),
    .init(name: "Faded Page", url: "https://www.fadedpage.com/", description: "Volunteer-produced ebooks with Canadian copyright notices.", category: "Classics"),
    .init(name: "Global Grey", url: "https://www.globalgreyebooks.com/", description: "Classic fiction, philosophy and nonfiction ebooks.", category: "Classics"),
    .init(name: "East of the Web", url: "https://www.eastoftheweb.com/", description: "Short stories across several genres.", category: "Short stories"),
    .init(name: "American Literature", url: "https://americanliterature.com/", description: "Stories, novels, poems and reading collections.", category: "Short stories"),
    .init(name: "Storynory", url: "https://www.storynory.com/", description: "Audio stories, myths and fairy tales with text.", category: "Audio"),
    .init(name: "ManyBooks", url: "https://manybooks.net/", description: "Ebook discovery with free titles and promotions; account requirements vary.", category: "Libraries"),
    .init(name: "Poetry Foundation", url: "https://www.poetryfoundation.org/", description: "Poems, poet biographies and editorial collections.", category: "Poetry"),
    .init(name: "Academy of American Poets", url: "https://poets.org/", description: "Poems, poet profiles and Poem-a-Day.", category: "Poetry"),
    .init(name: "Bartleby Literature", url: "https://www.bartleby.com/lit-hub/authors/", description: "Classic literature, verse and reference works.", category: "Classics"),
    .init(name: "The Literature Network", url: "https://www.online-literature.com/", description: "Classic texts, author biographies and literary discussion.", category: "Classics"),
    .init(name: "ibiblio — Elegant Ebooks", url: "https://www.ibiblio.org/ebooks/", description: "A selection of classic ebooks in PDF format.", category: "Classics"),
    .init(name: "The Online Books Page", url: "https://onlinebooks.library.upenn.edu/", description: "University of Pennsylvania directory of freely accessible books.", category: "Libraries"),
    .init(name: "DailyLit", url: "https://writingatlas.com/dailylit/", description: "Serialized reading and short-story discovery.", category: "Short stories"),
]
