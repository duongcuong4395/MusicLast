//
//  PreviewControls.swift
//  MusicLast
//

import SwiftUI

/// Makes a row play its track. Without a preview, it leads to the whole song.
struct PreviewButton<Label: View>: View {
    @Environment(PreviewPlayer.self) private var player
    @Environment(FullSong.self) private var fullSong
    
    let track: Track
    @ViewBuilder var label: () -> Label
    
    var body: some View {
        let hasPreview = track.previewURL != nil
        Button {
            if hasPreview {
                player.toggle(track)
            } else {
                fullSong.watch(track)
            }
        } label: {
            label().contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu { FullSongMenuItems(track: track) }
        .accessibilityValue(player.state(of: track)?.spoken ?? "")
        .accessibilityHint(hasPreview ? "Plays a short preview" : "Looks for the song on YouTube")
        // Keeps VoiceOver from talking over the music.
        .accessibilityAddTraits(hasPreview ? .startsMediaSession : [])
    }
}

/// What a tap on the track does now.
struct PreviewSymbol: View {
    @Environment(PreviewPlayer.self) private var player
    
    let track: Track
    
    var body: some View {
        let state = player.state(of: track)
        // The image stays in place while loading, so that the row keeps its height.
        Image(systemName: track.previewURL == nil ? "play.rectangle" : state.symbolName)
            .contentTransition(.symbolEffect(.replace))
            .opacity(state == .loading ? 0 : 1)
            .overlay {
                if state == .loading { ProgressView().controlSize(.small) }
            }
            .accessibilityHidden(true)
    }
}

extension PreviewPlayer.State? {
    var symbolName: String {
        switch self {
        case .playing: "pause.fill"
        case .failed: "arrow.clockwise"
        case .loading, .paused, .ended, nil: "play.fill"
        }
    }
}

extension PreviewPlayer.State {
    var spoken: String {
        switch self {
        case .loading: "Loading"
        case .playing: "Playing"
        case .paused: "Paused"
        case .ended: "Preview ended"
        case .failed: "Could not be played"
        }
    }
}
