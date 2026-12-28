//
//  ExploreView.swift
//  MusicLast
//

import SwiftUI
import WrappingHStack

struct ExploreView: View {
    let model: ExploreViewModel
    
    @Namespace private var animation
    
    var body: some View {
        VStack {
            if model.isWaitingForGenres {
                GenrePlaceholder()
            } else {
                WrappingHStack(horizontalSpacing: 10, verticalSpacing: 10) {
                    ForEach(visibleGenres, id: \.self) { genre in
                        GenreButton(name: genre, isSelected: model.selectedGenre == genre) {
                            withAnimation { model.toggle(genre) }
                        }
                        .matchedGeometryEffect(id: genre, in: animation)
                    }
                }
            }
            AlbumListView(albums: model.albums, state: model.state, title: "Popular this month",
                          emptyMessage: "There are no popular albums right now.", retry: model.retry)
        }
        .onAppear(perform: model.load)
        .task(id: model.state) { await model.loadGenres() }
    }
    
    /// Picking a genre hides the others and leaves the room to its albums.
    private var visibleGenres: [String] {
        model.selectedGenre.map { [$0] } ?? model.genres
    }
}

/// Takes about as much room as the genres will, so the albums do not jump when they arrive.
private struct GenrePlaceholder: View {
    private static let widths = [3, 4, 10, 9, 5, 16, 11, 7, 15, 8, 17, 8, 3, 9, 10, 8, 9, 15, 7, 7]
    
    var body: some View {
        WrappingHStack(horizontalSpacing: 10, verticalSpacing: 10) {
            ForEach(Self.widths.indices, id: \.self) { index in
                GenreButton(name: String(repeating: "a", count: Self.widths[index]), isSelected: false) {}
            }
        }
        .redacted(reason: .placeholder)
        .disabled(true)
        .accessibilityHidden(true)
    }
}

struct GenreButton: View {
    let name: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text("# \(name)")
                .font(.caption.bold())
                .padding(.vertical, 5)
                .padding(.horizontal, 10)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
