//
//  PlayerBar.swift
//  MusicLast
//

import SwiftUI

/// The current preview, above the tab bar. Swipe it down to close it.
struct PlayerBar: View {
    let player: PreviewPlayer
    let track: Track
    
    @Environment(FullSong.self) private var fullSong
    @State private var drag: CGFloat = 0
    
    var body: some View {
        VStack(spacing: 0) {
            preview
            Divider()
            fullSongs
        }
        .padding(.leading, 12)
        .padding(.trailing, 8)
        .padding(.top, 8)
        .background {
            RoundedRectangle(cornerRadius: 16)
                .fill(.regularMaterial)
                .strokeBorder(.white.opacity(0.1))
                .shadow(color: .black.opacity(0.4), radius: 10, y: 4)
        }
        .frame(maxWidth: 560)
        // The bar stays small, or it would hide the screen it belongs to.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .offset(y: drag)
        .gesture(
            DragGesture()
                .onChanged { drag = max(0, $0.translation.height) }
                .onEnded { value in
                    if value.translation.height > 30 {
                        player.close()
                    } else {
                        withAnimation(.snappy) { drag = 0 }
                    }
                }
        )
        .onChange(of: player.state) { _, state in
            if state == .failed {
                AccessibilityNotification.Announcement("This preview could not be played.").post()
            }
        }
    }
    
    private var preview: some View {
        HStack(spacing: 12) {
            TurningRecord(isTurning: player.state == .playing) {
                VinylDisc(size: 44)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(track.title)
                    .font(.itemTitle)
                Text(player.state == .failed ? "This preview could not be played." : track.artistName)
                    .font(.caption)
                    .foregroundStyle(.quiet)
                Text("Preview provided courtesy of iTunes")
                    .font(.caption2)
                    .foregroundStyle(.quiet)
                    // Apple asks for this note, so it must not be cut off.
                    .lineLimit(2)
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            playButton
        }
        .padding(.bottom, 8)
    }
    
    /// Apple wants the link to its store next to every preview.
    private var fullSongs: some View {
        HStack(spacing: 0) {
            // Large text has no room for the title. VoiceOver reads it with each link.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 18) {
                    Text("Full song").foregroundStyle(.quiet)
                    fullSongLinks
                }
                fullSongLinks
            }
            .lineLimit(1)
            Spacer(minLength: 0)
            Button("Close player", systemImage: "xmark", action: player.close)
                .labelStyle(.iconOnly)
                .foregroundStyle(.quiet)
                .frame(minWidth: 44, minHeight: 44)
        }
        .font(.footnote.weight(.semibold))
    }
    
    private var fullSongLinks: some View {
        HStack(spacing: 18) {
            Button { fullSong.watch(track) } label: {
                Text("YouTube").frame(minHeight: 44).contentShape(Rectangle())
            }
            .accessibilityLabel("Watch the full song on YouTube")
            if let url = track.webURL {
                Link(destination: url) {
                    Text("Apple Music").frame(minHeight: 44).contentShape(Rectangle())
                }
                .accessibilityLabel("Open the full song in Apple Music")
            }
        }
    }
    
    private var playButton: some View {
        Button {
            player.toggle(track)
        } label: {
            PreviewSymbol(track: track)
                .font(.headline)
                // The ring around it has a fixed size.
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .frame(width: 36, height: 36)
                .background { ProgressRing(player: player) }
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(player.state == .playing || player.state == .loading ? "Pause preview" : "Play preview")
    }
}

/// Separate, so that only this is drawn again while the preview goes on.
private struct ProgressRing: View {
    let player: PreviewPlayer
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(.white.opacity(0.2), lineWidth: 2.5)
            Circle()
                .trim(from: 0, to: player.progress)
                .stroke(.tint, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.2), value: player.progress)
        }
    }
}

extension View {
    /// Shows the player bar at the bottom while there is something to play.
    /// - Parameter height: how much of the bottom it covers.
    func playerBar(_ player: PreviewPlayer, height: Binding<CGFloat>) -> some View {
        overlay(alignment: .bottom) {
            ZStack {
                if let track = player.track {
                    PlayerBar(player: player, track: track)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 8)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .onGeometryChange(for: CGFloat.self, of: \.size.height) { height.wrappedValue = $0 }
            .animation(.snappy, value: player.track == nil)
        }
    }
}
