//
//  ArtistDetailView.swift
//  MusicLast
//

import SwiftUI

struct ArtistDetailView: View {
    @State private var model: ArtistDetailViewModel
    
    private let animation: Namespace.ID
    private let close: () -> Void
    private let listHeight = UIScreen.main.bounds.height / 2.5
    
    init(artist: Artist, service: any MusicService, animation: Namespace.ID, close: @escaping () -> Void) {
        _model = State(initialValue: ArtistDetailViewModel(artist: artist, service: service))
        self.animation = animation
        self.close = close
    }
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack {
                Button(action: close) {
                    Label("Back", systemImage: "chevron.left")
                        .font(.title3)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Divider()
                ArtistHeader(model: model)
                    .matchedGeometryEffect(id: model.artist.id, in: animation)
                AlbumListView(albums: model.albums.items, state: model.albums.state, title: "Albums",
                              emptyMessage: "This artist has no albums yet.", retry: model.albums.retry)
                    .frame(height: listHeight)
                TopTrackListView(tracks: model.tracks)
                    .frame(height: listHeight)
            }
        }
        .task { await model.load() }
        .onDisappear(perform: model.cancel)
    }
}

private struct ArtistHeader: View {
    let model: ArtistDetailViewModel
    
    var body: some View {
        VStack(alignment: .leading) {
            HStack(spacing: 12) {
                ArtistAvatar(name: model.artist.name)
                VStack(alignment: .leading) {
                    Text(model.artist.name)
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .accessibilityAddTraits(.isHeader)
                    if let genre = model.artist.genre {
                        Text(genre)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }
            Group {
                if let detail = model.detail.value {
                    facts(detail)
                } else {
                    DetailStateView(state: model.detail.state) {
                        Task { await model.loadDetail() }
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
            .padding(10)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
        }
    }
    
    private func facts(_ detail: ArtistDetail) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            let origin = [detail.area, detail.activeYears].compactMap(\.self).joined(separator: " · ")
            if !origin.isEmpty {
                Text(origin)
                    .font(.caption.bold())
            }
            if !detail.genres.isEmpty {
                Text(detail.genres.map { "#\($0)" }.joined(separator: "  "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if !detail.links.isEmpty {
                HStack(spacing: 15) {
                    ForEach(detail.links) { link in
                        Link(link.title, destination: link.url)
                            .font(.caption)
                    }
                }
            }
            if origin.isEmpty, detail.genres.isEmpty, detail.links.isEmpty {
                Text("No details available.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
