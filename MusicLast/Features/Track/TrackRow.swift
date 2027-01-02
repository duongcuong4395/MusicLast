//
//  TrackRow.swift
//  MusicLast
//

import SwiftUI

/// Plays the track's preview. The arrow opens the track in Apple's store.
struct TrackRow: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let track: Track
    
    var body: some View {
        HStack(spacing: 0) {
            PreviewButton(track: track) {
                HStack(spacing: 14) {
                    cover
                    VStack(alignment: .leading, spacing: 3) {
                        Text(track.title)
                            .font(.itemTitle)
                            .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                        Text([track.artistName, track.albumTitle].compactMap(\.self).joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(.quiet)
                            .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                        // Large text needs the width for the title.
                        if typeSize.isAccessibilitySize { duration }
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    if !typeSize.isAccessibilitySize { duration }
                }
            }
            StoreLink(track: track)
        }
    }
    
    private var cover: some View {
        ArtworkView(artwork: track.artwork, title: track.albumTitle ?? track.title, size: 56, cornerRadius: 6,
                    hasText: track.previewURL == nil)
            .overlay {
                if track.previewURL != nil {
                    PreviewSymbol(track: track)
                        .font(.footnote)
                        .foregroundStyle(.white)
                        .dynamicTypeSize(...DynamicTypeSize.xLarge)
                        .frame(width: 30, height: 30)
                        .background(.black.opacity(0.6), in: Circle())
                }
            }
    }
    
    @ViewBuilder
    private var duration: some View {
        if let duration = track.duration {
            Text(duration.trackTime)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.quiet)
                .accessibilityLabel(duration.spokenTrackTime)
        }
    }
}
