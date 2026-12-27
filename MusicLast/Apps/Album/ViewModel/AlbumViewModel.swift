//
//  AlbumViewModel.swift
//  MusicLast
//
//  Created by Macbook on 14/10/24.
//

import Foundation

final class AlbumViewModel: ListViewModel<Album> {
    private let api = MusicLastAPI()
    
    func search(by album: String, after delay: Duration = .zero) {
        load(key: "search:\(album)", after: delay) { [api] in
            let response: APIResponse = try await api.searchAlbum(with: 30, and: 1, by: album)
            return response.results.albummatches?.albums ?? []
        }
    }
    
    func loadTopAlbums(of artist: String) {
        load(key: "artist:\(artist)") { [api] in
            let response: ArtistTopalbumsResponse = try await api.getTopAlbums(by: artist)
            return response.topalbums?.albums ?? []
        }
    }
}

final class AlbumDetailViewModel: DetailViewModel<AlbumDetailModel> {
    private let api = MusicLastAPI()
    
    func load(album: String, artist: String) async {
        await load {
            let response: AlbumDetailResponse = try await api.getInforAlbum(by: album, and: artist)
            return response.album
        }
    }
}
