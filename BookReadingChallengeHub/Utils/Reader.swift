import Foundation

// Ported from src/utils/reader.ts — splits paragraphs into ~page-sized chunks.
func readingPages(_ paragraphs: [String], targetWords: Int = 250) -> [String] {
    var pages: [String] = []
    var buffer: [String] = []
    var count = 0

    for paragraph in paragraphs {
        let words = paragraph.trimmingCharacters(in: .whitespacesAndNewlines)
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)

        if words.count > targetWords * 2 {
            if !buffer.isEmpty {
                pages.append(buffer.joined(separator: "\n\n"))
                buffer = []
                count = 0
            }
            var i = 0
            while i < words.count {
                pages.append(words[i ..< min(i + targetWords, words.count)].joined(separator: " "))
                i += targetWords
            }
            continue
        }

        if count + words.count > targetWords && !buffer.isEmpty {
            pages.append(buffer.joined(separator: "\n\n"))
            buffer = []
            count = 0
        }
        buffer.append(paragraph)
        count += words.count
    }

    if !buffer.isEmpty {
        pages.append(buffer.joined(separator: "\n\n"))
    }
    return pages
}
