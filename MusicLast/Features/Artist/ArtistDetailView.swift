//
//  ArtistDetailView.swift
//  MusicLast
//

import SwiftUI
import WrappingHStack

struct ArtistDetailView: View {
    @State private var model: ArtistDetailViewModel
    @State private var showsAllTracks = false
    
    private static let shortListCount = 8
    
    init(artist: Artist, service: any MusicService) {
        _model = State(initialValue: ArtistDetailViewModel(artist: artist, service: service))
    }
    
    var body: some View {
        // Covers arrive one by one, so take the colour from the first album that has one.
        let cover = model.albums.items.prefix(3).first { $0.artwork != nil }
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                ArtistHeader(model: model)
                    .padding(.horizontal, Layout.margin)
                albums
                tracks
                    .padding(.horizontal, Layout.margin)
            }
            .padding(.vertical, 8)
        }
        .coverTheme(artwork: cover?.artwork, title: model.artist.name)
        .task { await model.load() }
        .onDisappear(perform: model.cancel)
    }
    
    private var albums: some View {
        LoadableContent(state: model.albums.state, hasContent: !model.albums.items.isEmpty, emptyTitle: "No Albums",
                        emptyMessage: "This artist has no albums yet.", retry: model.albums.retry) {
            AlbumShelf(title: "Albums", albums: model.albums.items)
        }
    }
    
    private var tracks: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Tracks")
            LoadableContent(state: model.tracks.state, hasContent: !model.tracks.items.isEmpty, emptyTitle: "No Tracks",
                            emptyMessage: "This artist has no tracks yet.", retry: model.tracks.retry) {
                VStack(alignment: .leading, spacing: 14) {
                    RowGrid {
                        ForEach(showsAllTracks ? model.tracks.items : Array(model.tracks.items.prefix(Self.shortListCount))) {
                            TrackRow(track: $0)
                        }
                    }
                    if !showsAllTracks, model.tracks.items.count > Self.shortListCount {
                        Button {
                            withAnimation { showsAllTracks = true }
                        } label: {
                            Text("Show all \(model.tracks.items.count) tracks")
                                .font(.subheadline.bold())
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                    }
                }
            }
        }
    }
}

private struct ArtistHeader: View {
    let model: ArtistDetailViewModel
    
    @Environment(\.horizontalSizeClass) private var sizeClass
    
    var body: some View {
        let fan = CoverFan(albums: Array(model.albums.items.prefix(3)), name: model.artist.name)
        if sizeClass == .regular {
            HStack(spacing: 40) {
                fan.frame(width: CoverFan.width)
                about.frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            VStack(alignment: .leading, spacing: 14) {
                fan.frame(maxWidth: .infinity)
                about
            }
        }
    }
    
    private var about: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(model.artist.name)
                .font(.screenTitle)
                .accessibilityAddTraits(.isHeader)
            if let detail = model.detail.value {
                facts(detail)
            } else {
                if let genre = model.artist.genre {
                    Text(genre)
                        .font(.headline)
                        .foregroundStyle(.tint)
                }
                DetailStateView(state: model.detail.state) {
                    Task { await model.loadDetail() }
                }
                .frame(minHeight: 60)
            }
        }
    }
    
    @ViewBuilder
    private func facts(_ detail: ArtistDetail) -> some View {
        let origin = [detail.area, detail.activeYears].compactMap(\.self).joined(separator: " · ")
        if !origin.isEmpty {
            Text(origin)
                .font(.headline)
                .foregroundStyle(.tint)
        }
        if !detail.genres.isEmpty {
            GenreTags(genres: detail.genres)
        }
        if !detail.links.isEmpty {
            WrappingHStack(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 0) {
                ForEach(detail.links) { link in
                    Link(destination: link.url) {
                        HStack(spacing: 3) {
                            Text(link.title)
                            Image(systemName: "arrow.up.right")
                                .imageScale(.small)
                                .accessibilityHidden(true)
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                        .frame(minHeight: 44)
                    }
                }
            }
        }
    }
}

/// Up to three covers held like cards, or the artist's own record until there are any.
private struct CoverFan: View {
    let albums: [Album]
    let name: String
    
    private static let size: CGFloat = 150
    /// With the covers at the sides.
    static let width = size * 2.1
    
    var body: some View {
        let size = Self.size
        ZStack {
            if albums.isEmpty {
                VinylDisc(hue: DrawnCover.hue(for: name), size: size * 1.2, text: DrawnCover.initials(of: name))
            } else {
                // The first album lies on top, so draw it last.
                ForEach(Array(albums.enumerated()).reversed(), id: \.element.id) { index, album in
                    let side: Double = [0, -1, 1][index]
                    ArtworkView(artwork: album.artwork, title: album.title, size: size)
                        .shadow(color: .black.opacity(0.4), radius: 8, y: 5)
                        .scaleEffect(index == 0 ? 1 : 0.86)
                        .rotationEffect(.degrees(side * 9))
                        .offset(x: side * size * 0.56, y: index == 0 ? 0 : 8)
                }
            }
        }
        .frame(height: size * 1.25)
        .accessibilityHidden(true)
    }
}
