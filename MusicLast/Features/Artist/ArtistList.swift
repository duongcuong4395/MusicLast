//
//  ArtistList.swift
//  MusicLast
//

import SwiftUI

struct ArtistList: View {
    let artists: [Artist]
    
    var body: some View {
        LazyVStack(spacing: 14) {
            ForEach(artists) { artist in
                NavigationLink(value: Route.artist(artist)) {
                    ArtistRow(artist: artist)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// The open databases have no artist photos, so each artist gets a record of their own.
private struct ArtistRow: View {
    let artist: Artist
    
    var body: some View {
        HStack(spacing: 14) {
            VinylDisc(hue: DrawnCover.hue(for: artist.name), size: 64, text: DrawnCover.initials(of: artist.name))
            VStack(alignment: .leading, spacing: 3) {
                Text(artist.name)
                    .font(.system(.headline, design: .serif))
                if let genre = artist.genre {
                    Text(genre)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
    }
}
