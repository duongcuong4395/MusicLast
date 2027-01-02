//
//  CombinedMusicService.swift
//  MusicLast
//

import Foundation

/// `MusicService` made of three sources. Apple's store answers searches and lists an artist's work, because MusicBrainz
/// often turns searches away. ListenBrainz knows what is popular. MusicBrainz adds covers and facts, and the app still
/// works when it is busy.
struct CombinedMusicService: MusicService {
    let iTunes: ITunesClient
    let musicBrainz: MusicBrainzClient
    let listenBrainz: ListenBrainzClient
    private let cache = ResponseCache()
    
    init(iTunes: ITunesClient, musicBrainz: MusicBrainzClient, listenBrainz: ListenBrainzClient) {
        self.iTunes = iTunes
        self.musicBrainz = musicBrainz
        self.listenBrainz = listenBrainz
    }
    
    init(userAgent: String, transport: any HTTPTransport = URLSessionTransport()) {
        // The addresses are constants, so they cannot fail at run time.
        func client(_ url: String) -> APIClient {
            APIClient(baseURL: URL(string: url)!, userAgent: userAgent,
                      limiter: RateLimiter(interval: .seconds(1)), transport: transport)
        }
        // Apple allows about 20 requests per minute, and answers 403 beyond that.
        let iTunes = APIClient(baseURL: URL(string: "https://itunes.apple.com")!, userAgent: userAgent,
                               limiter: RateLimiter(interval: .seconds(4), burst: 5), transport: transport,
                               maxAttempts: 3, busyStatuses: [403, 429, 503])
        self.init(iTunes: ITunesClient(api: iTunes),
                  musicBrainz: MusicBrainzClient(api: client("https://musicbrainz.org/ws/2")),
                  listenBrainz: ListenBrainzClient(api: client("https://api.listenbrainz.org/1")))
    }
    
    // MARK: Home
    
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
    
    // MARK: Search
    
    func searchAlbums(_ text: String) async throws -> [Album] {
        try await cache.value(for: "albums:\(text.lowercased())", lifetime: .seconds(3600)) {
            try await iTunes.searchAlbums(text)
        }
    }
    
    func searchArtists(_ text: String) async throws -> [Artist] {
        try await cache.value(for: "artists:\(text.lowercased())", lifetime: .seconds(3600)) {
            try await iTunes.searchArtists(text)
        }
    }
    
    func searchTracks(_ text: String) async throws -> [Track] {
        try await cache.value(for: "tracks:\(text.lowercased())", lifetime: .seconds(3600)) {
            try await iTunes.searchTracks(text)
        }
    }
    
    func covers(for queries: [CoverQuery], by method: CoverMethod) async throws -> [CoverQuery: Artwork] {
        let key = queries.map { "\($0.appleAlbumID ?? "")|\($0.albumTitle)|\($0.artistName)" }.joined(separator: "\n")
        return try await cache.value(for: "covers:\(method):\(key)", lifetime: .seconds(3600)) {
            switch method {
            case .appleLink: try await musicBrainz.linkedCovers(for: queries)
            case .name: try await musicBrainz.matchingCovers(for: queries)
            }
        }
    }
    
    // MARK: Details
    
    func tracks(of album: Album) async throws -> [Track] {
        try await cache.value(for: "tracks-of:\(album.id)", lifetime: .seconds(3600)) {
            switch album.source {
            case .iTunes: try await iTunes.tracks(albumID: album.id)
            case .musicBrainz: try await musicBrainz.tracks(albumID: album.id)
            }
        }
    }
    
    func storeEdition(of album: Album, with tracks: [Track]) async throws -> StoreEdition? {
        try await cache.value(for: "edition:\(album.id)", lifetime: .seconds(3600)) {
            try await iTunes.edition(of: album, with: tracks)
        }
    }
    
    func detail(of artist: Artist) async throws -> ArtistDetail {
        let store = artist.webURL.map { ArtistLink(title: "Apple Music", url: $0) }
        do {
            let id = try await musicBrainzID(of: artist)
            var detail = try await cache.value(for: "artist:\(id)", lifetime: .seconds(3600)) {
                try await musicBrainz.artistDetail(id: id)
            }
            if let store { detail.links.insert(store, at: 0) }
            return detail
        } catch MusicServiceError.notFound {
            return ArtistDetail(genres: [artist.genre].compactMap(\.self), links: [store].compactMap(\.self))
        }
    }
    
    func albums(by artist: Artist) async throws -> [Album] {
        try await cache.value(for: "albums-by:\(artist.id)", lifetime: .seconds(3600)) {
            try await iTunes.albums(artistID: artist.id)
        }
    }
    
    func tracks(by artist: Artist) async throws -> [Track] {
        try await cache.value(for: "tracks-by:\(artist.id)", lifetime: .seconds(3600)) {
            try await iTunes.tracks(artistID: artist.id)
        }
    }
    
    private func musicBrainzID(of artist: Artist) async throws -> String {
        try await cache.value(for: "id-of:\(artist.id)", lifetime: .seconds(24 * 3600)) {
            try await musicBrainz.artistID(appleArtistID: artist.id)
        }
    }
}
