//
//  TrackViewModel.swift
//  MusicLast
//
//  Created by Macbook on 14/10/24.
//

import Foundation

final class TrackViewModel: ListViewModel<TrackModel> {
    private let api = MusicLastAPI()
    
    func search(by track: String, after delay: Duration = .zero) {
        load(key: track, after: delay) { [api] in
            let response: APIResponse = try await api.searchTrack(with: 30, and: 1, by: track)
            return response.results.trackmatches?.tracks ?? []
        }
    }
}

final class TrackDetailViewModel: DetailViewModel<Track> {
    private let api = MusicLastAPI()
    
    func load(track: String, artist: String) async {
        await load {
            let response: InfoTrackResponse = try await api.getInfoTrack(by: artist, and: track)
            return response.track
        }
    }
}
