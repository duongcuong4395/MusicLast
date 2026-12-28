//
//  AlbumListView.swift
//  MusicLast
//

import SwiftUI

/// Albums side by side in one row. Shows nothing when there are none.
struct AlbumShelf: View {
    let title: String
    let albums: [Album]
    /// Opens the full list of this genre.
    var genre: String?
    
    var body: some View {
        if !albums.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                header
                    .padding(.horizontal, Layout.margin)
                ScrollView(.horizontal) {
                    LazyHStack(alignment: .top, spacing: 16) {
                        ForEach(albums) { album in
                            AlbumLink(album: album, origin: title) {
                                AlbumCard(album: album, size: 148)
                            }
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.viewAligned)
                .scrollIndicators(.hidden)
                .contentMargins(.horizontal, Layout.margin, for: .scrollContent)
            }
        }
    }
    
    @ViewBuilder
    private var header: some View {
        if let genre {
            NavigationLink(value: Route.genre(genre)) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.sectionTitle)
                    Image(systemName: "chevron.right")
                        .font(.subheadline.bold())
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isHeader)
        } else {
            SectionHeader(title: title)
        }
    }
}

/// Albums that fill the width of the screen.
struct AlbumGrid: View {
    let albums: [Album]
    let origin: String
    
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 16, alignment: .top)], spacing: 24) {
            ForEach(albums) { album in
                AlbumLink(album: album, origin: origin) {
                    AlbumCard(album: album)
                }
            }
        }
    }
}

struct AlbumCard: View {
    let album: Album
    /// Nil to fill the column.
    var size: CGFloat?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let size {
                cover(size)
            } else {
                Color.clear
                    .aspectRatio(1, contentMode: .fit)
                    .overlay {
                        GeometryReader { cover($0.size.width) }
                    }
            }
            // Everything on a shelf is as tall as the first album, so titles there get one line.
            AlbumCaption(album: album, titleLines: size == nil ? 2 : 1)
        }
        .frame(width: size)
    }
    
    private func cover(_ size: CGFloat) -> some View {
        ArtworkView(artwork: album.artwork, title: album.title, size: size)
            .shadow(color: .black.opacity(0.35), radius: 8, y: 5)
    }
}

struct AlbumCaption: View {
    let album: Album
    var titleFont = Font.itemTitle
    var titleLines = 2
    
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(album.title)
                .font(titleFont)
                .lineLimit(titleLines)
            Text([album.artistName, album.year].compactMap(\.self).joined(separator: " · "))
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .multilineTextAlignment(.leading)
    }
}

/// An album in a list.
struct AlbumRow: View {
    let album: Album
    
    var body: some View {
        HStack(spacing: 14) {
            ArtworkView(artwork: album.artwork, title: album.title, size: 72)
            VStack(alignment: .leading, spacing: 4) {
                AlbumCaption(album: album)
                if let genre = album.genres.first {
                    Text(genre.genreTitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tint)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
    }
}
