//
//  AlbumDetailView.swift
//  MusicLast
//

import SwiftUI

struct AlbumDetailView: View {
    @State private var model: AlbumDetailViewModel
    @State private var pulledOut: CGFloat = 0
    
    @Environment(PreviewPlayer.self) private var player
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    init(album: Album, savedTracks: [Track], service: any MusicService) {
        _model = State(initialValue: AlbumDetailViewModel(album: album, savedTracks: savedTracks, service: service))
    }
    
    var body: some View {
        let album = model.album, tracks = model.trackList
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                RecordSleeve(album: album, size: 240, pulledOut: pulledOut, isTurning: isPlaying(tracks))
                    .frame(maxWidth: .infinity)
                VStack(alignment: .leading, spacing: 10) {
                    Text(album.title)
                        .font(.screenTitle)
                        .accessibilityAddTraits(.isHeader)
                    Text([album.artistName, album.year].compactMap(\.self).joined(separator: " · "))
                        .font(.headline)
                        .foregroundStyle(.tint)
                    if !album.genres.isEmpty {
                        GenreTags(genres: Array(album.genres.prefix(5)))
                    }
                }
                ShelfSection(album: album, tracks: tracks ?? [])
                trackList(tracks)
                if let url = album.webURL {
                    Link(destination: url) {
                        Label("Open in Apple Music", systemImage: "arrow.up.right")
                            .font(.headline)
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(.tint, in: Capsule())
                    }
                }
            }
            .padding(Layout.margin)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .coverTheme(artwork: album.artwork, title: album.title)
        .task { await model.load() }
        .task {
            // Let the screen settle first, so the record is seen leaving its sleeve.
            if reduceMotion {
                pulledOut = 1
            } else {
                try? await Task.sleep(for: .milliseconds(350))
                withAnimation(.spring(duration: 0.8, bounce: 0.25)) { pulledOut = 1 }
            }
        }
        .onDisappear(perform: model.cancel)
    }
    
    private func isPlaying(_ tracks: [Track]?) -> Bool {
        tracks?.contains { player.state(of: $0) == .playing } ?? false
    }
    
    @ViewBuilder
    private func trackList(_ tracks: [Track]?) -> some View {
        if let tracks {
            AlbumTrackList(tracks: tracks)
        } else {
            DetailStateView(state: model.tracks.state) {
                Task { await model.load() }
            }
            .frame(maxWidth: .infinity, minHeight: 80)
        }
    }
}

private struct AlbumTrackList: View {
    let tracks: [Track]
    
    var body: some View {
        if tracks.isEmpty {
            Text("No track list available.")
                .foregroundStyle(.quiet)
        } else {
            let hasPreviews = tracks.contains { $0.previewURL != nil }
            VStack(spacing: 0) {
                // The same recording can appear twice on an album, so number the rows instead of using its ID.
                ForEach(Array(tracks.enumerated()), id: \.offset) { index, track in
                    PreviewButton(track: track) {
                        AlbumTrackRow(number: index + 1, track: track, hasSymbol: hasPreviews)
                    }
                    if index < tracks.count - 1 {
                        Divider().padding(.leading, 36)
                    }
                }
            }
        }
    }
}

private struct AlbumTrackRow: View {
    let number: Int
    let track: Track
    /// Also keeps the space free in rows without a preview, so that the durations line up.
    let hasSymbol: Bool
    
    @Environment(\.dynamicTypeSize) private var typeSize
    
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Text("\(number)")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.tint)
                .frame(minWidth: 22, alignment: .trailing)
            // Large text needs the whole width for the title.
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 0))
            layout {
                Text(track.title)
                    .font(.body)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let duration = track.duration {
                    Text(duration.trackTime)
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.quiet)
                        .accessibilityLabel(duration.spokenTrackTime)
                        .padding(.leading, typeSize.isAccessibilitySize ? 0 : 14)
                }
            }
            if hasSymbol {
                PreviewSymbol(track: track)
                    .font(.footnote)
                    .foregroundStyle(.tint)
                    .frame(minWidth: 20)
                    .opacity(track.previewURL == nil ? 0 : 1)
            }
        }
        .padding(.vertical, 11)
    }
}
