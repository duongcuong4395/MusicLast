//
//  TrackListView.swift
//  MusicLast
//

import SwiftUI

/// Tracks in the search results.
struct TrackListView: View {
    let tracks: ListLoader<Track>
    
    var body: some View {
        LoadableContent(state: tracks.state, hasContent: !tracks.items.isEmpty,
                        emptyTitle: "No Tracks", retry: tracks.retry) {
            ScrollView(showsIndicators: false) {
                LazyVStack {
                    ForEach(tracks.items) { track in
                        TrackRow(track: track, artworkSize: 60)
                    }
                }
            }
        }
    }
}

/// An artist's best known tracks, following the grid or list setting.
struct TopTrackListView: View {
    @Environment(DisplaySettings.self) private var display
    let tracks: ListLoader<Track>
    
    var body: some View {
        VStack {
            Text("Tracks")
                .font(.title3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            LoadableContent(state: tracks.state, hasContent: !tracks.items.isEmpty,
                            emptyTitle: "No Tracks", emptyMessage: "This artist has no tracks yet.",
                            retry: tracks.retry) {
                ScrollView(showsIndicators: false) {
                    LazyVGrid(columns: display.style.columns, spacing: 5) {
                        ForEach(tracks.items) { track in
                            switch display.style {
                            case .grid: TrackGridItem(track: track)
                            case .list: TrackRow(track: track, artworkSize: 44)
                            }
                        }
                    }
                }
            }
        }
    }
}

/// Opens the track's page in the browser.
struct TrackRow: View {
    @Environment(\.openURL) private var openURL
    let track: Track
    let artworkSize: CGFloat
    
    var body: some View {
        Button {
            if let url = track.webURL { openURL(url) }
        } label: {
            HStack {
                ArtworkView(artwork: track.artwork, title: track.albumTitle ?? track.title, size: artworkSize)
                VStack(alignment: .leading) {
                    Text(track.title)
                        .font(.system(size: 14, weight: .bold, design: .serif))
                    Text([track.artistName, track.albumTitle].compactMap(\.self).joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .multilineTextAlignment(.leading)
                Spacer()
                if let duration = track.duration {
                    Text(duration.trackTime)
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                Image(systemName: "arrow.up.right")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(track.webURL == nil)
        .accessibilityHint("Opens the track's page outside the app")
    }
}

struct TrackGridItem: View {
    let track: Track
    
    var body: some View {
        VStack(alignment: .leading) {
            ArtworkView(artwork: track.artwork, title: track.albumTitle ?? track.title, size: 100)
            Text(track.title)
                .font(.caption.bold())
                .lineLimit(2)
                .frame(height: 40, alignment: .top)
        }
        .accessibilityElement(children: .combine)
    }
}
