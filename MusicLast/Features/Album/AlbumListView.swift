//
//  AlbumListView.swift
//  MusicLast
//

import SwiftUI

struct AlbumListView: View {
    @Environment(DisplaySettings.self) private var display
    
    let albums: [Album]
    let state: LoadState
    var title: String?
    var emptyMessage = "Try a different search."
    let retry: () -> Void
    
    var body: some View {
        VStack {
            if let title {
                Text(title)
                    .font(.title3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
            }
            LoadableContent(state: state, hasContent: !albums.isEmpty,
                            emptyTitle: "No Albums", emptyMessage: emptyMessage, retry: retry) {
                ScrollView(showsIndicators: false) {
                    LazyVGrid(columns: display.style.columns, spacing: 5) {
                        ForEach(albums) { album in
                            switch display.style {
                            case .grid: AlbumGridItem(album: album)
                            case .list: AlbumRow(album: album)
                            }
                        }
                    }
                }
            }
        }
    }
}

struct AlbumGridItem: View {
    let album: Album
    
    var body: some View {
        VStack {
            ArtworkView(artwork: album.artwork, title: album.title, size: 50)
            Text(album.title)
                .font(.caption.bold())
                .lineLimit(2)
                .frame(height: 40)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(album.title), \(album.artistName)")
    }
}
