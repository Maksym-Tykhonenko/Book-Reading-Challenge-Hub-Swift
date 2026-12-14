import Foundation
import Observation

/// Observable persistence store. Replaces src/storage/AppStorage.tsx
/// (AsyncStorage + React context) with FileManager-backed JSON.
@MainActor
@Observable
final class AppStore {
    private(set) var state: AppData = .defaults()
    private(set) var ready = false
    var error: String?

    private var readFailed = false
    private var dirty = false

    private let fileURL: URL
    private let writeQueue = DispatchQueue(label: "folio.store.write")

    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("BookReadingChallengeHub", isDirectory: true)
            try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
            self.fileURL = base.appendingPathComponent("app-v1.json")
        }
        hydrate()
    }

    // MARK: - Load

    func hydrate() {
        ready = false
        do {
            if FileManager.default.fileExists(atPath: fileURL.path) {
                let data = try Data(contentsOf: fileURL)
                state = try migrate(data)
            }
            readFailed = false
            error = nil
        } catch let AppDataError.message(message) {
            readFailed = true
            error = message.contains("Invalid") || message.contains("Duplicate")
                ? "Saved data is damaged. Restore a JSON backup in Settings."
                : "Saved data could not be loaded. Tap to retry."
        } catch {
            readFailed = true
            self.error = "Saved data could not be loaded. Tap to retry."
        }
        ready = true
    }

    // MARK: - Mutations

    func update(_ transform: (AppData) -> AppData) {
        dirty = true
        state = compactHistory(transform(state))
        persistIfNeeded()
    }

    func complete(_ entry: Completion) {
        update { value in
            guard !value.history.contains(where: { $0.id == entry.id }) else { return value }
            var next = value
            next.history.append(entry)
            return next
        }
    }

    func restore(_ data: Data) throws {
        let restored = try migrate(data)
        state = restored
        readFailed = false
        error = nil
        dirty = true
        persist(restored)
    }

    func retry() {
        if readFailed { hydrate() } else { persist(state) }
    }

    // MARK: - Save

    private func persistIfNeeded() {
        guard ready, dirty, !readFailed else { return }
        persist(state)
    }

    private func persist(_ value: AppData) {
        let url = fileURL
        writeQueue.async { [weak self] in
            do {
                let data = try JSONEncoder().encode(value)
                try data.write(to: url, options: .atomic)
                Task { @MainActor in self?.error = nil }
            } catch {
                Task { @MainActor in self?.error = "Changes could not be saved. Please try again." }
            }
        }
    }
}
