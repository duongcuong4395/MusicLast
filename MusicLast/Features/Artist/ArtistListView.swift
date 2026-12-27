//
//  ArtistListView.swift
//  MusicLast
//

import SwiftUI

struct ArtistListView: View {
    let artists: ListLoader<Artist>
    let animation: Namespace.ID
    let open: (Artist) -> Void
    
    var body: some View {
        LoadableContent(state: artists.state, hasContent: !artists.items.isEmpty,
                        emptyTitle: "No Artists", retry: artists.retry) {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 10) {
                    ForEach(artists.items) { artist in
                        Button {
                            open(artist)
                        } label: {
                            ArtistRow(artist: artist)
                        }
                        .buttonStyle(.plain)
                        .matchedGeometryEffect(id: artist.id, in: animation)
                    }
                }
            }
        }
    }
}

struct ArtistRow: View {
    let artist: Artist
    
    var body: some View {
        HStack(spacing: 12) {
            ArtistAvatar(name: artist.name)
            VStack(alignment: .leading) {
                Text(artist.name)
                    .font(.system(size: 14, weight: .bold, design: .serif))
                if let detail = artist.summary ?? artist.country {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

/// The open databases have no artist photos.
struct ArtistAvatar: View {
    let name: String
    
    var body: some View {
        DrawnCover(title: name, size: 44)
            .clipShape(Circle())
            .accessibilityHidden(true)
    }
}
