//
//  TrackRow.swift
//  MusicLast
//

import SwiftUI

/// Opens the track's page in the browser.
struct TrackRow: View {
    @Environment(\.openURL) private var openURL
    let track: Track
    
    var body: some View {
        Button {
            if let url = track.webURL { openURL(url) }
        } label: {
            HStack(spacing: 14) {
                ArtworkView(artwork: track.artwork, title: track.albumTitle ?? track.title, size: 56, cornerRadius: 6)
                VStack(alignment: .leading, spacing: 3) {
                    Text(track.title)
                        .font(.itemTitle)
                        .lineLimit(2)
                    Text([track.artistName, track.albumTitle].compactMap(\.self).joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if let duration = track.duration {
                    Text(duration.trackTime)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Image(systemName: "arrow.up.right")
                    .font(.caption.bold())
                    .foregroundStyle(.tint)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(track.webURL == nil)
        .accessibilityHint("Opens the track's page outside the app")
    }
}
