//
//  Navigation.swift
//  MusicLast
//

import SwiftUI

/// Screens that can be opened from a list.
enum Route: Hashable {
    /// `origin` is the list it was opened from. The same album can be in several.
    case album(Album, origin: String)
    case artist(Artist)
    case genre(String)
    
    fileprivate var coverID: String? {
        if case .album(let album, let origin) = self { "\(origin)/\(album.id)" } else { nil }
    }
}

/// Opens an album, with its cover growing into the next screen.
struct AlbumLink<Label: View>: View {
    @Environment(\.coverNamespace) private var namespace
    
    let album: Album
    let origin: String
    /// More for VoiceOver to say about the album.
    var detail: String?
    @ViewBuilder var label: () -> Label
    
    var body: some View {
        let route = Route.album(album, origin: origin)
        NavigationLink(value: route) {
            label().contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .coverSource(id: route.coverID, in: namespace)
        .accessibilityLabel([album.title, album.artistName, album.year, detail].compactMap(\.self).joined(separator: ", "))
    }
}

extension EnvironmentValues {
    @Entry var coverNamespace: Namespace.ID?
}

/// A tab with its own history of screens.
struct TabStack<Root: View>: View {
    let service: any MusicService
    let explore: ExploreViewModel
    @ViewBuilder var root: () -> Root
    
    @Namespace private var covers
    @State private var playerHeight: CGFloat = 0
    @Environment(PreviewPlayer.self) private var player
    @Environment(Shelf.self) private var shelf
    
    var body: some View {
        NavigationStack {
            // A safe area added to the stack does not reach the screens inside, so each one leaves room for the player.
            root()
                .safeAreaPadding(.bottom, playerHeight)
                .navigationDestination(for: Route.self) { route in
                    destination(route)
                        .safeAreaPadding(.bottom, playerHeight)
                        .navigationBarTitleDisplayMode(.inline)
                }
        }
        .environment(\.coverNamespace, covers)
        .playerBar(player, height: $playerHeight)
    }
    
    @ViewBuilder
    private func destination(_ route: Route) -> some View {
        switch route {
        case .album(let album, _):
            AlbumDetailView(album: album, savedTracks: shelf.item(for: album)?.tracks ?? [], service: service)
                .coverDestination(id: route.coverID, in: covers)
        case .artist(let artist):
            ArtistDetailView(artist: artist, service: service)
        case .genre(let genre):
            GenreView(genre: genre, hue: explore.hue(of: genre), albums: explore.albums(in: genre))
        }
    }
}

private extension View {
    @ViewBuilder
    func coverSource(id: String?, in namespace: Namespace.ID?) -> some View {
        if #available(iOS 18, *), let id, let namespace {
            matchedTransitionSource(id: id, in: namespace)
        } else {
            self
        }
    }
    
    @ViewBuilder
    func coverDestination(id: String?, in namespace: Namespace.ID) -> some View {
        if #available(iOS 18, *), let id {
            navigationTransition(.zoom(sourceID: id, in: namespace))
        } else {
            self
        }
    }
}
