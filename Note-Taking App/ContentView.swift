import SwiftUI
import Combine

struct Note: Identifiable, Codable {
    let id: UUID
    var title: String
    var content: String
    var isCompleted: Bool

    init(id: UUID = UUID(), title: String, content: String, isCompleted: Bool = false) {
        self.id = id
        self.title = title
        self.content = content
        self.isCompleted = isCompleted
    }
}

class NotesViewModel: ObservableObject {
    @Published var notes: [Note] = [] {
        didSet {
            saveNotes()
        }
    }

    @AppStorage("savedNotes") private var savedNotesData: Data = Data()

    init() {
        loadNotes()
    }

    func addNote(title: String, content: String) {
        notes.append(Note(title: title, content: content))
    }

    func updateNote(note: Note, title: String, content: String) {
        if let index = notes.firstIndex(where: { $0.id == note.id }) {
            notes[index].title = title
            notes[index].content = content
        }
    }

    func toggleCompletion(note: Note) {
        if let index = notes.firstIndex(where: { $0.id == note.id }) {
            notes[index].isCompleted.toggle()
        }
    }

    func deleteNotes(at offsets: IndexSet) {
        notes.remove(atOffsets: offsets)
    }

    private func saveNotes() {
        if let encoded = try? JSONEncoder().encode(notes) {
            savedNotesData = encoded
        }
    }

    private func loadNotes() {
        if let decoded = try? JSONDecoder().decode([Note].self, from: savedNotesData) {
            notes = decoded
        }
    }
}

struct ContentView: View {
    @StateObject private var viewModel = NotesViewModel()
    @State private var showingAddNote = false

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [.blue.opacity(0.15), .white],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                List {
                    ForEach(viewModel.notes) { note in
                        NavigationLink {
                            NoteDetailView(note: note, viewModel: viewModel)
                        } label: {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(note.title)
                                        .font(.headline)
                                        .strikethrough(note.isCompleted)
                                        .foregroundColor(note.isCompleted ? .gray : .primary)

                                    Text(note.content)
                                        .font(.subheadline)
                                        .lineLimit(1)
                                        .strikethrough(note.isCompleted)
                                        .foregroundColor(note.isCompleted ? .gray : .secondary)
                                }

                                Spacer()

                                if note.isCompleted {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                }
                            }
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.white.opacity(0.8))
                            )
                        }
                    }
                    .onDelete(perform: viewModel.deleteNotes)
                }
                .listStyle(.plain)
                .padding(.horizontal, 8)
            }
            .navigationTitle("My Notes")
            .toolbar {
                Button {
                    showingAddNote = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                }
            }
            .sheet(isPresented: $showingAddNote) {
                AddEditNoteView(viewModel: viewModel)
            }
        }
    }
}

struct NoteDetailView: View {
    let note: Note
    @ObservedObject var viewModel: NotesViewModel
    @State private var showingEditView = false

    var body: some View {
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 16) {
                Text(note.title)
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .strikethrough(note.isCompleted)

                ScrollView {
                    Text(note.content)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding()

            Spacer()

            Button(note.isCompleted ? "Mark as Incomplete" : "Mark as Complete") {
                viewModel.toggleCompletion(note: note)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(note.isCompleted ? .orange : .green)
            .foregroundColor(.white)
            .cornerRadius(10)
            .padding(.horizontal)

            Spacer()
        }
        .navigationTitle("Note Details")
        .toolbar {
            Button("Edit") {
                showingEditView = true
            }
        }
        .sheet(isPresented: $showingEditView) {
            AddEditNoteView(viewModel: viewModel, noteToEdit: note)
        }
    }
}

struct AddEditNoteView: View {
    @ObservedObject var viewModel: NotesViewModel
    var noteToEdit: Note?

    @Environment(\.dismiss) var dismiss
    @State private var title = ""
    @State private var content = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                TextEditor(text: $content)
                    .frame(height: 150)
            }
            .navigationTitle(noteToEdit == nil ? "New Note" : "Edit Note")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let note = noteToEdit {
                            viewModel.updateNote(note: note, title: title, content: content)
                        } else {
                            viewModel.addNote(title: title, content: content)
                        }
                        dismiss()
                    }
                    .disabled(title.isEmpty)
                }
            }
            .onAppear {
                if let note = noteToEdit {
                    title = note.title
                    content = note.content
                }
            }
        }
    }
}

@main
struct NoteTakingApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
