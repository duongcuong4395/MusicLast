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
    /// From the shelf. Shown at once, and all there is without a connection.
    private let savedTracks: [Track]
    @ObservationIgnored private let service: any MusicService
    
    init(album: Album, savedTracks: [Track] = [], service: any MusicService) {
        original = album
        self.savedTracks = savedTracks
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
        return (edition?.tracks ?? tracks.value ?? (savedTracks.isEmpty ? nil : savedTracks))?.map { track in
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
        // Saved tracks lack only their previews. Those come from the store, so MusicBrainz is not needed again.
        if original.source == .iTunes || savedTracks.isEmpty {
            await tracks.load { [service, original] in try await service.tracks(of: original) }
        }
        // The album is complete without previews, so they may be missing when the store does not answer.
        let tracks = tracks.value ?? savedTracks
        if original.source != .iTunes, edition == nil, !tracks.isEmpty {
            edition = try? await service.storeEdition(of: original, with: tracks)
        }
    }
    
    /// Frees the services for whatever the user does next.
    func cancel() {
        withCover.cancel()
    }
}
