//
//  SearchPageView.swift
//  MusicLast
//

import SwiftUI

struct SearchPageView: View {
    @Bindable var search: SearchViewModel
    let explore: ExploreViewModel
    let animation: Namespace.ID
    let openArtist: (Artist) -> Void
    
    var body: some View {
        VStack {
            SearchField(text: $search.text)
            Divider()
            if search.query.isEmpty {
                ExploreView(model: explore)
            } else {
                HStack {
                    ForEach(SearchScope.allCases, id: \.self) { scope in
                        SearchScopeButton(scope: scope, isActive: search.scope == scope) {
                            withAnimation { search.scope = scope }
                        }
                    }
                }
                results
            }
        }
    }
    
    @ViewBuilder
    private var results: some View {
        switch search.scope {
        case .album:
            AlbumListView(albums: search.albums.items, state: search.albums.state, retry: search.albums.retry)
        case .artist:
            ArtistListView(artists: search.artists, animation: animation, open: openArtist)
        case .track:
            TrackListView(tracks: search.tracks)
        }
    }
}

struct SearchField: View {
    @Binding var text: String
    
    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .padding(.leading, 5)
                .accessibilityHidden(true)
            // Names of artists and albums are rarely dictionary words, so autocorrect would change them.
            TextField("Enter album, track, artist", text: $text)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
            
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle")
                }
                .padding(.trailing, 5)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.vertical, 3)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

struct SearchScopeButton: View {
    let scope: SearchScope
    let isActive: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 20) {
                Image(systemName: iconName)
                Text(scope.rawValue)
                    .font(isActive ? .callout.bold() : .callout)
            }
            .padding(.vertical, 5)
            .padding(.horizontal, 10)
            .background(.ultraThinMaterial.opacity(isActive ? 1 : 0),
                        in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }
    
    private var iconName: String {
        let name = switch scope {
        case .album: "magazine"
        case .artist: "person.2.crop.square.stack"
        case .track: "newspaper"
        }
        return isActive ? name + ".fill" : name
    }
}
