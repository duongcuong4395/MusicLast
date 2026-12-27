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
    let topAlbums = ListLoader<Album>()
    let topTracks = ListLoader<Track>()
    
    @ObservationIgnored private let service: any MusicService
    
    init(artist: Artist, service: any MusicService) {
        self.artist = artist
        self.service = service
    }
    
    /// Each part loads and fails on its own, so one busy service does not hide the rest.
    func load() async {
        let id = artist.id
        topAlbums.load(key: id) { [service] in try await service.topAlbums(artistID: id) }
        topTracks.load(key: id) { [service] in try await service.topTracks(artistID: id) }
        await loadDetail()
    }
    
    func loadDetail() async {
        await detail.load { [service, id = artist.id] in try await service.artistDetail(id: id) }
    }
}
