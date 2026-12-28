//
//  AlbumDetailViewModel.swift
//  MusicLast
//

import Foundation

@MainActor
@Observable
final class AlbumDetailViewModel {
    let tracks = DetailLoader<[Track]>()
    
    /// The album may be opened before its cover was found, so look for that here too.
    private let withCover = ListLoader<Album>()
    private let original: Album
    @ObservationIgnored private let service: any MusicService
    
    init(album: Album, service: any MusicService) {
        original = album
        self.service = service
    }
    
    var album: Album { withCover.items.first ?? original }
    
    func load() async {
        if original.artwork == nil {
            withCover.load(key: original.id, steps: service.coverSteps()) { [original] in [original] }
        }
        await tracks.load { [service, original] in try await service.tracks(of: original) }
    }
    
    /// Frees the services for whatever the user does next.
    func cancel() {
        withCover.cancel()
    }
}
