//
//  TrackRow.swift
//  MusicLast
//

import SwiftUI

/// Opens the track's page in the browser.
struct TrackRow: View {
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var typeSize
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
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                    Text([track.artistName, track.albumTitle].compactMap(\.self).joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(.quiet)
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                    if typeSize.isAccessibilitySize { details }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if !typeSize.isAccessibilitySize { details }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(track.webURL == nil)
        .accessibilityHint(track.webURL == nil ? "" : "Opens the track's page outside the app")
    }
    
    /// Next to the title, or below it when large text needs the width.
    private var details: some View {
        HStack(spacing: 14) {
            if let duration = track.duration {
                Text(duration.trackTime)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.quiet)
                    .accessibilityLabel(duration.spokenTrackTime)
            }
            Image(systemName: "arrow.up.right")
                .font(.caption.bold())
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
        }
    }
}
