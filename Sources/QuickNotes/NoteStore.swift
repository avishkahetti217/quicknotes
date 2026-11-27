import Foundation

struct Note: Identifiable, Codable, Hashable {
    let id: UUID
    var text: String
    let createdAt: Date
    var updatedAt: Date?
}

/// Persists notes as JSON in ~/Library/Application Support/QuickNotes/notes.json
@MainActor
final class NoteStore: ObservableObject {
    static let shared = NoteStore()

    @Published private(set) var notes: [Note] = []

    let folderURL: URL
    private let fileURL: URL

    private init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        folderURL = base.appendingPathComponent("QuickNotes", isDirectory: true)
        fileURL = folderURL.appendingPathComponent("notes.json")
        try? FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        load()
    }

    // MARK: - Mutations

    func add(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        notes.append(Note(id: UUID(), text: trimmed, createdAt: Date(), updatedAt: nil))
        save()
    }

    func update(_ note: Note, text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let i = notes.firstIndex(where: { $0.id == note.id }) else { return }
        if trimmed.isEmpty {
            notes.remove(at: i)
        } else {
            notes[i].text = trimmed
            notes[i].updatedAt = Date()
        }
        save()
    }

    func delete(_ note: Note) {
        notes.removeAll { $0.id == note.id }
        save()
    }

    // MARK: - Queries

    /// Distinct days (start of day) that have notes, newest first.
    func days(matching query: String = "") -> [Date] {
        let cal = Calendar.current
        let set = Set(filtered(query).map { cal.startOfDay(for: $0.createdAt) })
        return set.sorted(by: >)
    }

    /// Notes created on the given day, newest first.
    func notes(on day: Date, matching query: String = "") -> [Note] {
        let cal = Calendar.current
        return filtered(query)
            .filter { cal.isDate($0.createdAt, inSameDayAs: day) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    private func filtered(_ query: String) -> [Note] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return notes }
        return notes.filter { $0.text.localizedCaseInsensitiveContains(q) }
    }

    // MARK: - Persistence

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            notes = try decoder.decode([Note].self, from: data)
        } catch {
            // Keep a copy of the unreadable file rather than overwriting it.
            let backup = folderURL.appendingPathComponent("notes-corrupt-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.copyItem(at: fileURL, to: backup)
            NSLog("QuickNotes: failed to decode notes: \(error)")
        }
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        do {
            let data = try encoder.encode(notes)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            NSLog("QuickNotes: failed to save notes: \(error)")
        }
    }
}
