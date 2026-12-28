//
//  SearchPageView.swift
//  MusicLast
//

import SwiftUI

struct SearchPageView: View {
    @Bindable var search: SearchViewModel
    let explore: ExploreViewModel
    
    @Environment(DisplaySettings.self) private var display
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if search.query.isEmpty {
                    browse
                } else {
                    scopes
                    results
                }
            }
            .padding(.horizontal, Layout.margin)
            .padding(.vertical, 8)
        }
        .navigationTitle("Search")
        .searchable(text: $search.text, placement: .navigationBarDrawer(displayMode: .always), prompt: "Albums, artists, tracks")
        // Names of artists and albums are rarely dictionary words, so autocorrect would change them.
        .autocorrectionDisabled()
        .textInputAutocapitalization(.never)
        .scrollDismissesKeyboard(.immediately)
        .coverTheme(artwork: topAlbum?.artwork, title: topAlbum?.title ?? "Search")
        // VoiceOver stays in the search field, so say what came back.
        .onChange(of: search.resultSummary) { _, summary in
            if let summary { AccessibilityNotification.Announcement(summary).post() }
        }
    }
    
    /// The best match gives the results their colour.
    private var topAlbum: Album? {
        search.query.isEmpty ? nil : search.albums.items.first
    }
    
    @ViewBuilder
    private var browse: some View {
        if !explore.genres.isEmpty {
            SectionHeader(title: "Browse by genre")
            GenreCards(model: explore)
        }
    }
    
    private var scopes: some View {
        HStack(spacing: 8) {
            // Scrolls when large text does not fit.
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(SearchScope.allCases, id: \.self) { scope in
                        ScopeButton(title: scope.title, isActive: search.scope == scope) {
                            withAnimation(.snappy) { search.scope = scope }
                        }
                    }
                }
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            if search.scope == .album {
                Button {
                    withAnimation(.snappy) { display.style.toggle() }
                } label: {
                    Image(systemName: display.style == .grid ? "list.bullet" : "square.grid.2x2")
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(display.style == .grid ? "Show as list" : "Show as grid")
            }
        }
        .frame(minHeight: 44)
    }
    
    @ViewBuilder
    private var results: some View {
        switch search.scope {
        case .album:
            LoadableContent(state: search.albums.state, hasContent: !search.albums.items.isEmpty,
                            emptyTitle: "No Albums", retry: search.albums.retry) {
                switch display.style {
                case .grid:
                    AlbumGrid(albums: search.albums.items, origin: "search")
                case .list:
                    RowGrid {
                        ForEach(search.albums.items) { album in
                            AlbumLink(album: album, origin: "search") { AlbumRow(album: album) }
                        }
                    }
                }
            }
        case .artist:
            LoadableContent(state: search.artists.state, hasContent: !search.artists.items.isEmpty,
                            emptyTitle: "No Artists", retry: search.artists.retry) {
                ArtistList(artists: search.artists.items)
            }
        case .track:
            LoadableContent(state: search.tracks.state, hasContent: !search.tracks.items.isEmpty,
                            emptyTitle: "No Tracks", retry: search.tracks.retry) {
                RowGrid {
                    ForEach(search.tracks.items) { TrackRow(track: $0) }
                }
            }
        }
    }
}

private struct ScopeButton: View {
    let title: String
    let isActive: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isActive ? AnyShapeStyle(.black) : AnyShapeStyle(.primary))
                .padding(.horizontal, 16)
                .frame(minHeight: 36)
                .background(isActive ? AnyShapeStyle(.tint) : AnyShapeStyle(.white.opacity(0.12)), in: Capsule())
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }
}

private extension SearchScope {
    var title: String {
        switch self {
        case .album: "Albums"
        case .artist: "Artists"
        case .track: "Tracks"
        }
    }
}
