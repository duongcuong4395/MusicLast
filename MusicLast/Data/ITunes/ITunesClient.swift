//
//  ITunesClient.swift
//  MusicLast
//

import Foundation

/// Search in Apple's store, and what it knows about the results. Its artwork is left out on purpose:
/// Apple allows it only for promoting its store.
struct ITunesClient: Sendable {
    let api: APIClient
    
    func searchAlbums(_ text: String) async throws -> [Album] {
        Self.albums(from: try await search(text, entity: "album"))
    }
    
    func searchArtists(_ text: String) async throws -> [Artist] {
        // Some artists are listed several times with nothing to tell them apart.
        var seen = Set<String>()
        return try await search(text, entity: "musicArtist").compactMap(Artist.init)
            .filter { seen.insert("\($0.name)|\($0.genre ?? "")".lowercased()).inserted }
    }
    
    func searchTracks(_ text: String) async throws -> [Track] {
        Self.tracks(from: try await search(text, entity: "song"))
    }
    
    func albums(artistID: String) async throws -> [Album] {
        Self.albums(from: try await lookup(artistID, entity: "album", limit: 50))
    }
    
    func tracks(artistID: String) async throws -> [Track] {
        Self.tracks(from: try await lookup(artistID, entity: "song", limit: 50))
    }
    
    func tracks(albumID: String) async throws -> [Track] {
        try await lookup(albumID, entity: "song", limit: 200).compactMap(Track.init)
    }
    
    /// Looks for the songs instead of the album. That takes one request instead of two, and finds more:
    /// 14 of 16 popular albums, against 8 by album title.
    func edition(of album: Album, with tracks: [Track]) async throws -> StoreEdition? {
        let title = AlbumMatching.key(album.title)
        let found = try await search("\(album.title) \(album.artistName)", entity: "song", limit: 200).filter {
            AlbumMatching.key($0.collectionName ?? "") == title && AlbumMatching.isSameArtist($0.artistName ?? "", album.artistName)
        }
        let songs = Dictionary(found.compactMap(Track.init).map { (AlbumMatching.key($0.title), $0) }) { first, _ in first }
        guard !title.isEmpty, !songs.isEmpty else { return nil }
        return StoreEdition(webURL: found.lazy.compactMap(\.collectionViewUrl).first, tracks: tracks.map { track in
            guard let song = songs[AlbumMatching.key(track.title)] else { return track }
            var track = track
            track.webURL = song.webURL
            track.previewURL = song.previewURL
            return track
        })
    }
    
    private func search(_ text: String, entity: String, limit: Int = 50) async throws -> [ITunesDTO.Item] {
        let response: ITunesDTO.Response = try await api.get("search", query: [
            URLQueryItem(name: "term", value: text), URLQueryItem(name: "media", value: "music"),
            URLQueryItem(name: "entity", value: entity), URLQueryItem(name: "limit", value: String(limit))
        ])
        return response.results
    }
    
    /// The answer starts with the item itself, followed by what belongs to it.
    private func lookup(_ id: String, entity: String, limit: Int) async throws -> [ITunesDTO.Item] {
        let response: ITunesDTO.Response = try await api.get("lookup", query: [
            URLQueryItem(name: "id", value: id), URLQueryItem(name: "entity", value: entity),
            URLQueryItem(name: "limit", value: String(limit))
        ])
        return response.results
    }
    
    /// One edition of each album. Singles are listed only when there is nothing else.
    private static func albums(from items: [ITunesDTO.Item]) -> [Album] {
        var seen = Set<String>()
        let all = items.compactMap(Album.init)
            .filter { seen.insert("\(AlbumMatching.key($0.title))|\($0.artistName)".lowercased()).inserted }
        let albums = all.filter { !$0.title.hasSuffix(" - Single") }
        return albums.isEmpty ? all : albums
    }
    
    /// One recording of each song.
    private static func tracks(from items: [ITunesDTO.Item]) -> [Track] {
        var seen = Set<String>()
        return items.compactMap(Track.init)
            .filter { seen.insert("\($0.title)|\($0.artistName)".lowercased()).inserted }
    }
}

// MARK: - Mapping

private extension Album {
    init?(_ dto: ITunesDTO.Item) {
        guard dto.wrapperType == "collection", let id = dto.collectionId, let title = dto.collectionName else { return nil }
        self.init(id: String(id), title: title, artistName: dto.artistName ?? "", year: dto.releaseDate.year,
                  genres: [dto.primaryGenreName].compactMap(\.self), source: .iTunes, webURL: dto.collectionViewUrl)
    }
}

private extension Artist {
    init?(_ dto: ITunesDTO.Item) {
        guard dto.wrapperType == "artist", let id = dto.artistId, let name = dto.artistName else { return nil }
        self.init(id: String(id), name: name, genre: dto.primaryGenreName, webURL: dto.artistLinkUrl)
    }
}

private extension Track {
    init?(_ dto: ITunesDTO.Item) {
        guard dto.wrapperType == "track", let id = dto.trackId, let title = dto.trackName else { return nil }
        self.init(id: String(id), title: title, artistName: dto.artistName ?? "", albumTitle: dto.collectionName,
                  appleAlbumID: dto.collectionId.map { String($0) }, duration: dto.trackTimeMillis.map { .milliseconds($0) },
                  webURL: dto.trackViewUrl, previewURL: dto.previewUrl)
    }
}
