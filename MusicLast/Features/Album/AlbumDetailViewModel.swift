//
//  AlbumDetailViewModel.swift
//  MusicLast
//

import Foundation

@MainActor
@Observable
final class AlbumDetailViewModel {
    let tracks = DetailLoader<[Track]>()
    private var edition: StoreEdition?
    
    /// The album may be opened before its cover was found, so look for that here too.
    private let withCover = ListLoader<Album>()
    private let original: Album
    @ObservationIgnored private let service: any MusicService
    
    init(album: Album, service: any MusicService) {
        original = album
        self.service = service
    }
    
    var album: Album {
        var album = withCover.items.first ?? original
        album.webURL = album.webURL ?? edition?.webURL
        return album
    }
    
    /// The tracks with everything needed to show them outside this screen. Nil until they are loaded.
    var trackList: [Track]? {
        let album = album
        return (edition?.tracks ?? tracks.value)?.map { track in
            var track = track
            if track.artistName.isEmpty { track.artistName = album.artistName }
            track.albumTitle = track.albumTitle ?? album.title
            track.artwork = track.artwork ?? album.artwork
            return track
        }
    }
    
    func load() async {
        if original.artwork == nil {
            withCover.load(key: original.id, steps: service.coverSteps()) { [original] in [original] }
        }
        await tracks.load { [service, original] in try await service.tracks(of: original) }
        // The album is complete without previews, so they may be missing when the store does not answer.
        if original.source != .iTunes, edition == nil, let tracks = tracks.value, !tracks.isEmpty {
            edition = try? await service.storeEdition(of: original, with: tracks)
        }
    }
    
    /// Frees the services for whatever the user does next.
    func cancel() {
        withCover.cancel()
    }
}
