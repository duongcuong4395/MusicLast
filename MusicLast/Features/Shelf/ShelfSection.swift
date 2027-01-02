//
//  ShelfSection.swift
//  MusicLast
//

import SwiftUI

/// On an album's page: puts it on the shelf, then takes a rating and a note.
struct ShelfSection: View {
    @Environment(Shelf.self) private var shelf
    
    let album: Album
    let tracks: [Track]
    
    @State private var isWriting = false
    @State private var isConfirming = false
    
    var body: some View {
        let item = shelf.item(for: album)
        Group {
            if let item {
                saved(item)
            } else {
                Button {
                    withAnimation(.snappy) { shelf.add(album, tracks: tracks) }
                } label: {
                    Label("Add to shelf", systemImage: "plus")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .overlay { Capsule().strokeBorder(.tint, lineWidth: 1.5) }
                        .contentShape(Capsule())
                }
                .foregroundStyle(.tint)
            }
        }
        .sensoryFeedback(.success, trigger: item != nil) { _, isSaved in isSaved }
        // Covers and tracks may arrive after the album was saved.
        .onChange(of: album) { shelf.complete(album, tracks: tracks) }
        .onChange(of: tracks) { shelf.complete(album, tracks: tracks) }
    }
    
    private func saved(_ item: ShelfItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("On your shelf", systemImage: "checkmark")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.tint)
                Spacer()
                removeButton(item)
            }
            RatingControl(rating: item.rating) { rating in
                withAnimation(.snappy) { shelf.rate(item, rating) }
            }
            // The first star lines up with the text.
            .padding(.leading, -8)
            noteButton(item)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
        .sheet(isPresented: $isWriting) {
            NoteEditor(title: item.album.title, note: item.note) { shelf.write($0, about: item) }
        }
    }
    
    private func removeButton(_ item: ShelfItem) -> some View {
        Button {
            if item.hasOpinion {
                isConfirming = true
            } else {
                remove(item)
            }
        } label: {
            Image(systemName: "trash")
                .font(.subheadline)
                .foregroundStyle(.quiet)
                .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Remove from shelf")
        .confirmationDialog("Remove from shelf?", isPresented: $isConfirming, titleVisibility: .visible) {
            Button("Remove", role: .destructive) { remove(item) }
        } message: {
            Text("Your rating and note for this album will be deleted.")
        }
    }
    
    private func noteButton(_ item: ShelfItem) -> some View {
        Button {
            isWriting = true
        } label: {
            Group {
                if item.note.isEmpty {
                    Label("Write a note", systemImage: "square.and.pencil")
                        .foregroundStyle(.tint)
                } else {
                    Text(item.note)
                        .font(.system(.body, design: .serif))
                        .multilineTextAlignment(.leading)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(item.note.isEmpty ? "" : "Edits your note")
    }
    
    private func remove(_ item: ShelfItem) {
        withAnimation(.snappy) { shelf.remove(item) }
    }
}

private struct NoteEditor: View {
    let title: String
    let note: String
    let save: (String) -> Void
    
    @State private var text: String
    @FocusState private var isFocused: Bool
    @Environment(\.dismiss) private var dismiss
    
    init(title: String, note: String, save: @escaping (String) -> Void) {
        self.title = title
        self.note = note
        self.save = save
        _text = State(initialValue: note)
    }
    
    var body: some View {
        NavigationStack {
            TextEditor(text: $text)
                .font(.system(.body, design: .serif))
                .focused($isFocused)
                .scrollContentBackground(.hidden)
                .padding(.horizontal, 12)
                .accessibilityLabel("Note")
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            save(text)
                            dismiss()
                        }
                        .disabled(text == note)
                    }
                }
        }
        .presentationDetents([.medium, .large])
        // A swipe must not throw away what was written.
        .interactiveDismissDisabled(text != note)
        .onAppear { isFocused = true }
    }
}
