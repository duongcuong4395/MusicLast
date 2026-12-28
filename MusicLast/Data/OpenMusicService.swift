//
//  OpenMusicService.swift
//  MusicLast
//

import Foundation

/// `MusicService` backed by open data: MusicBrainz for search and facts, ListenBrainz for popularity.
struct OpenMusicService: MusicService {
    let musicBrainz: MusicBrainzClient
    let listenBrainz: ListenBrainzClient
    /// How long search results may wait to be ranked.
    let rankingLimit: Duration
    private let cache = ResponseCache()
    
    init(musicBrainz: MusicBrainzClient, listenBrainz: ListenBrainzClient, rankingLimit: Duration = .seconds(2)) {
        self.musicBrainz = musicBrainz
        self.listenBrainz = listenBrainz
        self.rankingLimit = rankingLimit
    }
    
    init(userAgent: String, transport: any HTTPTransport = URLSessionTransport()) {
        func client(_ url: String) -> APIClient {
            // The addresses are constants, so this cannot fail at run time.
            APIClient(baseURL: URL(string: url)!, userAgent: userAgent,
                      limiter: RateLimiter(interval: .seconds(1)), transport: transport)
        }
        self.init(musicBrainz: MusicBrainzClient(api: client("https://musicbrainz.org/ws/2")),
                  listenBrainz: ListenBrainzClient(api: client("https://api.listenbrainz.org/1")))
    }
    
    func popularAlbums() async throws -> [Album] {
        try await cache.value(for: "popular", lifetime: .seconds(24 * 3600)) {
            try await listenBrainz.popularAlbums()
        }
    }
    
    func facts(albumIDs: [String]) async throws -> [String: AlbumFacts] {
        try await cache.value(for: "facts:\(albumIDs.joined(separator: ","))", lifetime: .seconds(24 * 3600)) {
            try await listenBrainz.facts(albumIDs: albumIDs)
        }
    }
    
    func searchAlbums(_ text: String) async throws -> [Album] {
        let matches = try await cache.value(for: "albums:\(text.lowercased())", lifetime: .seconds(3600)) {
            try await musicBrainz.searchAlbums(text)
        }
        return try await rank(matches, as: .album)
    }
    
    func searchArtists(_ text: String) async throws -> [Artist] {
        let matches = try await cache.value(for: "artists:\(text.lowercased())", lifetime: .seconds(3600)) {
            try await musicBrainz.searchArtists(text)
        }
        return try await rank(matches, as: .artist)
    }
    
    func searchTracks(_ text: String) async throws -> [Track] {
        let matches = try await cache.value(for: "tracks:\(text.lowercased())", lifetime: .seconds(3600)) {
            try await musicBrainz.searchTracks(text)
        }
        // The database lists every recording of a song. Keep the best known one per artist.
        var seen = Set<String>()
        return try await rank(matches, as: .track)
            .filter { seen.insert("\($0.title)|\($0.artistName)".lowercased()).inserted }
    }
    
    func artistDetail(id: String) async throws -> ArtistDetail {
        try await cache.value(for: "artist:\(id)", lifetime: .seconds(3600)) {
            try await musicBrainz.artistDetail(id: id)
        }
    }
    
    func topAlbums(artistID: String) async throws -> [Album] {
        try await cache.value(for: "topAlbums:\(artistID)", lifetime: .seconds(3600)) {
            try await listenBrainz.topAlbums(artistID: artistID)
        }
    }
    
    func topTracks(artistID: String) async throws -> [Track] {
        try await cache.value(for: "topTracks:\(artistID)", lifetime: .seconds(3600)) {
            try await listenBrainz.topTracks(artistID: artistID)
        }
    }
    
    func tracks(albumID: String) async throws -> [Track] {
        try await cache.value(for: "tracks-of:\(albumID)", lifetime: .seconds(3600)) {
            try await musicBrainz.tracks(albumID: albumID)
        }
    }
    
    /// MusicBrainz scores only how well the text matches, so many items tie.
    /// Listener counts put the one people most likely mean first.
    private func rank<Item: Identifiable & Sendable>(
        _ matches: [MusicBrainzClient.Match<Item>], as kind: ListenBrainzClient.Kind
    ) async throws -> [Item] where Item.ID == String {
        guard let listeners = try await listeners(kind, ids: matches.map(\.item.id)) else {
            return matches.map(\.item)
        }
        func weight(_ match: MusicBrainzClient.Match<Item>) -> Double {
            Double(match.score) * log10(Double(listeners[match.item.id] ?? 0) + 10)
        }
        return matches.enumerated()
            .sorted { (weight($0.element), -$0.offset) > (weight($1.element), -$1.offset) }
            .map(\.element.item)
    }
    
    /// Listener counts, or nil if they fail or take longer than `rankingLimit`. Results in the original order
    /// are better than a long wait. A late answer still reaches the cache, so the next search can use it.
    private func listeners(_ kind: ListenBrainzClient.Kind, ids: [String]) async throws -> [String: Int]? {
        let (answers, continuation) = AsyncStream.makeStream(of: [String: Int]?.self)
        let request = Task {
            let key = "listeners:\(ids.joined(separator: ","))"
            continuation.yield(try? await cache.value(for: key, lifetime: .seconds(24 * 3600)) {
                try await listenBrainz.listeners(kind, ids: ids)
            })
        }
        let timer = Task {
            try await Task.sleep(for: rankingLimit)
            continuation.yield(nil)
        }
        defer { timer.cancel() }
        
        for await answer in answers {
            return answer
        }
        // The stream ends early only when the search was cancelled.
        request.cancel()
        throw CancellationError()
    }
}
