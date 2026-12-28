//
//  ArtistDetailViewModel.swift
//  MusicLast
//

import Foundation

@MainActor
@Observable
final class ArtistDetailViewModel {
    let artist: Artist
    let detail = DetailLoader<ArtistDetail>()
    let albums = ListLoader<Album>()
    let tracks = ListLoader<Track>()
    
    @ObservationIgnored private let service: any MusicService
    
    init(artist: Artist, service: any MusicService) {
        self.artist = artist
        self.service = service
    }
    
    /// Each part loads and fails on its own, so one busy service does not hide the rest.
    func load() async {
        albums.load(key: artist.id, steps: service.coverSteps()) { [service, artist] in
            try await service.albums(by: artist)
        }
        tracks.load(key: artist.id, steps: service.coverSteps()) { [service, artist] in
            try await service.tracks(by: artist)
        }
        await loadDetail()
    }
    
    /// Frees the services for whatever the user does next.
    func cancel() {
        albums.cancel()
        tracks.cancel()
    }
    
    func loadDetail() async {
        await detail.load { [service, artist] in try await service.detail(of: artist) }
    }
}
