//
//  AlbumRow.swift
//  MusicLast
//

import SwiftUI

/// An album in a list. The track list is requested only when the row is opened.
struct AlbumRow: View {
    @Environment(\.musicService) private var service
    @State private var tracks = DetailLoader<[Track]>()
    @State private var isExpanded = false
    
    let album: Album
    
    var body: some View {
        HStack(alignment: .top) {
            ArtworkView(artwork: album.artwork, title: album.title, size: 100)
            VStack(alignment: .leading) {
                ExpandableRowHeader(isExpanded: $isExpanded) {
                    VStack(alignment: .leading) {
                        Text(album.title)
                            .font(.system(size: 14, weight: .bold, design: .serif))
                        Text([album.artistName, album.year].compactMap(\.self).joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if !album.genres.isEmpty {
                            Text(album.genres.prefix(3).map { "#\($0)" }.joined(separator: "  "))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                if isExpanded {
                    if let tracks = tracks.value {
                        AlbumTrackList(tracks: tracks)
                        if let url = album.webURL {
                            Link("Open in Apple Music", destination: url)
                                .font(.caption.bold())
                                .padding(.bottom, 8)
                        }
                    } else {
                        DetailStateView(state: tracks.state) {
                            Task { await load() }
                        }
                    }
                }
            }
        }
        .task(id: isExpanded) {
            if isExpanded { await load() }
        }
    }
    
    private func load() async {
        guard let service else { return }
        await tracks.load { [album] in try await service.tracks(of: album) }
    }
}

struct AlbumTrackList: View {
    let tracks: [Track]
    
    var body: some View {
        if tracks.isEmpty {
            Text("No track list available.")
                .font(.caption)
                .foregroundStyle(.secondary)
        } else {
            VStack(alignment: .leading, spacing: 4) {
                // The same recording can appear twice on an album, so number the rows instead of using its ID.
                ForEach(Array(tracks.enumerated()), id: \.offset) { index, track in
                    HStack(alignment: .firstTextBaseline) {
                        Text("\(index + 1)")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                        Text(track.title)
                        Spacer()
                        if let duration = track.duration {
                            Text(duration.trackTime)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }
                    .font(.caption)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.bottom, 8)
        }
    }
}
