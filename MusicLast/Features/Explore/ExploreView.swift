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
            WrappingHStack(horizontalSpacing: 10, verticalSpacing: 10) {
                ForEach(visibleGenres, id: \.self) { genre in
                    GenreButton(name: genre, isSelected: model.selectedGenre == genre) {
                        withAnimation { model.toggle(genre) }
                    }
                    .matchedGeometryEffect(id: genre, in: animation)
                }
            }
            AlbumListView(albums: model.albums, state: model.state, title: "Popular this month",
                          emptyMessage: "There are no popular albums right now.", retry: model.retry)
        }
        .onAppear(perform: model.load)
    }
    
    /// Picking a genre hides the others and leaves the room to its albums.
    private var visibleGenres: [String] {
        model.selectedGenre.map { [$0] } ?? model.genres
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
