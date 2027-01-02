//
//  MusicService.swift
//  MusicLast
//

import Foundation

/// Everything the screens need from a music catalogue.
/// View models depend on this protocol, so tests and other data sources can replace it.
protocol MusicService: Sendable {
    /// Albums many people are listening to now, without year and genres.
    func popularAlbums() async throws -> [Album]
    /// Year and genres by album ID. Albums nothing is known about are left out.
    func facts(albumIDs: [String]) async throws -> [String: AlbumFacts]
    
    /// Results of a search come without covers.
    func searchAlbums(_ text: String) async throws -> [Album]
    func searchArtists(_ text: String) async throws -> [Artist]
    func searchTracks(_ text: String) async throws -> [Track]
    
    /// Covers for albums that came without one. Those that cannot be found are left out.
    func covers(for queries: [CoverQuery], by method: CoverMethod) async throws -> [CoverQuery: Artwork]
    
    func detail(of artist: Artist) async throws -> ArtistDetail
    func albums(by artist: Artist) async throws -> [Album]
    func tracks(by artist: Artist) async throws -> [Track]
    
    func tracks(of album: Album) async throws -> [Track]
    /// Adds previews to tracks that came without. Nil when the store does not have the album.
    func storeEdition(of album: Album, with tracks: [Track]) async throws -> StoreEdition?
}

enum MusicServiceError: Error, Equatable {
    case offline
    case timedOut
    /// The service kept refusing because of its load, even after retries.
    case busy
    case notFound
    case server(status: Int)
    case invalidResponse
    
    var message: String {
        switch self {
        case .offline:
            "You appear to be offline. Check your connection and try again."
        case .timedOut:
            "The request took too long. Please try again."
        case .busy:
            "The music database is busy right now. Please try again in a moment."
        case .notFound:
            "This item is no longer in the music database."
        case .server, .invalidResponse:
            "Something went wrong while loading. Please try again."
        }
    }
}
