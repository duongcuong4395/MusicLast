//
//  PreviewControls.swift
//  MusicLast
//

import SwiftUI

/// Makes a row play its track. A track without a preview stays plain text.
struct PreviewButton<Label: View>: View {
    @Environment(PreviewPlayer.self) private var player
    
    let track: Track
    @ViewBuilder var label: () -> Label
    
    var body: some View {
        if track.previewURL == nil {
            label()
                .accessibilityElement(children: .combine)
        } else {
            Button {
                player.toggle(track)
            } label: {
                label().contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(player.state(of: track)?.spoken ?? "")
            .accessibilityHint("Plays a short preview")
            // Keeps VoiceOver from talking over the music.
            .accessibilityAddTraits(.startsMediaSession)
        }
    }
}

/// What a tap on the track does now.
struct PreviewSymbol: View {
    @Environment(PreviewPlayer.self) private var player
    
    let track: Track
    
    var body: some View {
        let state = player.state(of: track)
        ZStack {
            if state == .loading {
                ProgressView().controlSize(.small)
            } else {
                Image(systemName: state.symbolName)
                    .contentTransition(.symbolEffect(.replace))
            }
        }
        .accessibilityHidden(true)
    }
}

extension PreviewPlayer.State? {
    var symbolName: String {
        switch self {
        case .playing: "pause.fill"
        case .failed: "arrow.clockwise"
        case .loading, .paused, nil: "play.fill"
        }
    }
}

extension PreviewPlayer.State {
    var spoken: String {
        switch self {
        case .loading: "Loading"
        case .playing: "Playing"
        case .paused: "Paused"
        case .failed: "Could not be played"
        }
    }
}

/// Leads to the track in Apple's store. Apple wants this next to every preview.
struct StoreLink: View {
    let track: Track
    
    var body: some View {
        if let url = track.webURL {
            Link(destination: url) {
                Image(systemName: "arrow.up.right")
                    .font(.caption.bold())
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .foregroundStyle(.tint)
            .accessibilityLabel("Open \(track.title) in Apple Music")
        }
    }
}
