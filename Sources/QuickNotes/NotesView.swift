import SwiftUI

struct NotesView: View {
    @EnvironmentObject private var store: NoteStore
    @State private var selectedDay: Date?
    @State private var search = ""

    private var days: [Date] { store.days(matching: search) }

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedDay) {
                ForEach(monthGroups(days), id: \.month) { group in
                    Section(group.month.formatted(.dateTime.month(.wide).year())) {
                        ForEach(group.days, id: \.self) { day in
                            HStack {
                                Text(DayLabel.title(for: day))
                                Spacer()
                                Text("\(store.notes(on: day, matching: search).count)")
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                            }
                            .tag(day)
                        }
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 230)
            .overlay {
                if days.isEmpty {
                    Text(search.isEmpty ? "No notes yet" : "No matches")
                        .foregroundStyle(.secondary)
                }
            }
        } detail: {
            if let day = selectedDay, days.contains(day) {
                DayDetailView(day: day, search: search)
            } else {
                ContentUnavailableView("No notes",
                                       systemImage: "note.text",
                                       description: Text("Press ⌥⌘N anywhere to add a note."))
            }
        }
        .searchable(text: $search, placement: .sidebar, prompt: "Search notes")
        .onAppear(perform: ensureSelection)
        .onChange(of: store.notes) { ensureSelection() }
        .onChange(of: search) { ensureSelection() }
        .frame(minWidth: 680, minHeight: 420)
    }

    private func ensureSelection() {
        if let s = selectedDay, days.contains(s) { return }
        selectedDay = days.first
    }

    private func monthGroups(_ days: [Date]) -> [(month: Date, days: [Date])] {
        let cal = Calendar.current
        var result: [(month: Date, days: [Date])] = []
        for day in days {
            let month = cal.date(from: cal.dateComponents([.year, .month], from: day))!
            if result.last?.month == month {
                result[result.count - 1].days.append(day)
            } else {
                result.append((month, [day]))
            }
        }
        return result
    }
}

enum DayLabel {
    static func title(for day: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(day) { return "Today" }
        if cal.isDateInYesterday(day) { return "Yesterday" }
        return day.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }
}

struct DayDetailView: View {
    @EnvironmentObject private var store: NoteStore
    let day: Date
    let search: String
    @State private var editing: Note?

    var body: some View {
        let notes = store.notes(on: day, matching: search)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                Text(day.formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                    .font(.title2.bold())
                    .padding(.bottom, 4)
                ForEach(notes) { note in
                    NoteCard(note: note, onEdit: { editing = note })
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(DayLabel.title(for: day))
        .sheet(item: $editing) { note in
            EditNoteSheet(note: note)
        }
    }
}

struct NoteCard: View {
    @EnvironmentObject private var store: NoteStore
    let note: Note
    let onEdit: () -> Void
    @State private var hovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(note.createdAt.formatted(date: .omitted, time: .shortened))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                if note.updatedAt != nil {
                    Text("· edited").font(.caption).foregroundStyle(.tertiary)
                }
                Spacer()
                if hovering {
                    Button(action: copy) { Image(systemName: "doc.on.doc") }
                        .help("Copy")
                    Button(action: onEdit) { Image(systemName: "pencil") }
                        .help("Edit")
                    Button(role: .destructive) { store.delete(note) } label: { Image(systemName: "trash") }
                        .help("Delete")
                }
            }
            .buttonStyle(.borderless)
            Text(note.text)
                .font(.body)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10))
        .onHover { hovering = $0 }
        .contextMenu {
            Button("Copy", action: copy)
            Button("Edit…", action: onEdit)
            Divider()
            Button("Delete", role: .destructive) { store.delete(note) }
        }
    }

    private func copy() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(note.text, forType: .string)
    }
}

struct EditNoteSheet: View {
    @EnvironmentObject private var store: NoteStore
    @Environment(\.dismiss) private var dismiss
    let note: Note
    @State private var text = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Edit note").font(.headline)
            TextEditor(text: $text)
                .font(.body)
                .frame(minWidth: 460, minHeight: 200)
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Save") {
                    store.update(note, text: text)
                    dismiss()
                }
                .keyboardShortcut(.return, modifiers: .command)
            }
        }
        .padding(20)
        .onAppear { text = note.text }
    }
}
