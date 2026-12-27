//
//  ArtistViewModel.swift
//  MusicLast
//
//  Created by Macbook on 14/10/24.
//

import Foundation

final class ArtistViewModel: ListViewModel<ArtistModel> {
    /// The artist shown on the detail screen.
    @Published var modelDetail: ArtistModel?
    
    private let api = MusicLastAPI()
    
    func search(by artist: String, after delay: Duration = .zero) {
        load(key: artist, after: delay) { [api] in
            let response: APIResponse = try await api.searchArtist(with: 30, and: 1, by: artist)
            return response.results.artistmatches?.artists ?? []
        }
    }
}

final class ArtistDetailViewModel: DetailViewModel<ArtistDetailModel> {
    private let api = MusicLastAPI()
    
    func load(artist: String) async {
        await load {
            let response: ArtistDetailResponse = try await api.getInforArtist(by: artist)
            return response.artist
        }
    }
}

final class ArtistTopTracksViewModel: ListViewModel<ArtistTrackModel> {
    private let api = MusicLastAPI()
    
    func loadTopTracks(of artist: String) {
        load(key: artist) { [api] in
            let response: ArtistTopTrackResponse = try await api.getTopTracks(by: artist)
            return response.toptracks?.track ?? []
        }
    }
}
