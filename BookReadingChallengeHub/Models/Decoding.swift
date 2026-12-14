import Foundation

// Helpers that give Zod-like leniency: missing keys fall back to defaults,
// numbers are clamped to the same ranges as the TypeScript schema.

extension KeyedDecodingContainer {
    /// Decode a value, or return `fallback` when the key is absent or malformed.
    func value<T: Decodable>(_ key: Key, _ fallback: T) -> T {
        (try? decodeIfPresent(T.self, forKey: key)) ?? fallback
    }

    /// Decode an optional value; malformed values become nil.
    func optional<T: Decodable>(_ key: Key) -> T? {
        (try? decodeIfPresent(T.self, forKey: key)) ?? nil
    }
}

func clampInt(_ value: Int, _ range: ClosedRange<Int>) -> Int {
    min(max(value, range.lowerBound), range.upperBound)
}

func clampDouble(_ value: Double, _ range: ClosedRange<Double>) -> Double {
    min(max(value, range.lowerBound), range.upperBound)
}

/// The `integer` schema in model.ts: a non-negative int capped at 100_000.
let integerRange = 0 ... 100_000

enum ISO8601 {
    private static let withFraction: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
    private static let plain: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    /// Matches JavaScript's `new Date().toISOString()` (milliseconds + "Z").
    static func string(from date: Date = Date()) -> String {
        withFraction.string(from: date)
    }

    static func date(from string: String) -> Date? {
        withFraction.date(from: string) ?? plain.date(from: string)
    }
}
