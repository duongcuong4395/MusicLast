//
//  ExploreView.swift
//  MusicLast
//

import SwiftUI

/// The home page: this month's chart, then the same albums by genre.
struct ExploreView: View {
    let model: ExploreViewModel
    
    /// The record in front, which gives the page its colour.
    @State private var featuredID: String?
    
    private static let featuredCount = 8
    
    var body: some View {
        let featured = Array(model.albums.prefix(Self.featuredCount))
        let front = featured.first { $0.id == featuredID } ?? featured.first
        ScrollView {
            LoadableContent(state: model.state, hasContent: !featured.isEmpty, emptyTitle: "No Albums",
                            emptyMessage: "There are no popular albums right now.", retry: model.retry) {
                LazyVStack(alignment: .leading, spacing: 36) {
                    VStack(alignment: .leading, spacing: 14) {
                        SectionHeader(title: "Popular this month")
                            .padding(.horizontal, Layout.margin)
                        FeaturedRecords(albums: featured, frontID: $featuredID)
                    }
                    AlbumShelf(title: "More from the chart", albums: Array(model.albums.dropFirst(Self.featuredCount)))
                    ForEach(model.genres.prefix(6), id: \.self) { genre in
                        AlbumShelf(title: genre.genreTitle, albums: model.albums(in: genre), genre: genre)
                    }
                    Text("Search by the iTunes Store. Music data from MusicBrainz and ListenBrainz. Covers from the Cover Art Archive.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, Layout.margin)
                }
                .padding(.vertical, 8)
            }
        }
        .navigationTitle("MusicLast")
        .coverTheme(artwork: front?.artwork, title: front?.title ?? "MusicLast")
    }
}

/// Records to flip through. The one in front is full size.
private struct FeaturedRecords: View {
    let albums: [Album]
    @Binding var frontID: String?
    
    private let size: CGFloat = 236
    
    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: 18) {
                ForEach(albums) { album in
                    AlbumLink(album: album, origin: "featured") {
                        VStack(alignment: .leading, spacing: 14) {
                            RecordSleeve(album: album, size: size)
                            AlbumCaption(album: album, titleFont: .coverTitle, titleLines: 1)
                                .frame(width: size, alignment: .leading)
                        }
                    }
                    .scrollTransition(axis: .horizontal) { content, phase in
                        content
                            .scaleEffect(phase.isIdentity ? 1 : 0.88, anchor: .leading)
                            .opacity(phase.isIdentity ? 1 : 0.55)
                    }
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $frontID)
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, Layout.margin, for: .scrollContent)
    }
}
