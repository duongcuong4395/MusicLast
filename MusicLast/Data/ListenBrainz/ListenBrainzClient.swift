//
//  ListenBrainzClient.swift
//  MusicLast
//

import Foundation

/// What people listen to: popular albums, an artist's best known work, and listener counts.
struct ListenBrainzClient: Sendable {
    enum Kind: String {
        case album = "release-group"
        case artist = "artist"
        case track = "recording"
        
        var bodyKey: String {
            rawValue.replacingOccurrences(of: "-", with: "_") + "_mbids"
        }
    }
    
    let api: APIClient
    
    /// Popular albums this month. Large fan communities can fill the chart, so each artist gets at most two.
    func popularAlbums(perArtist limit: Int = 2) async throws -> [Album] {
        let response: ListenBrainzDTO.SitewideAlbums = try await api.get("stats/sitewide/release-groups", query: [
            URLQueryItem(name: "range", value: "month"), URLQueryItem(name: "count", value: "100")
        ])
        var albumsByArtist: [String: Int] = [:]
        var seen = Set<String>()
        var albums = response.payload.releaseGroups.compactMap { dto -> Album? in
            guard let id = dto.id, seen.insert(id).inserted else { return nil }
            let artist = dto.artistIDs?.first ?? dto.artistName
            albumsByArtist[artist, default: 0] += 1
            guard albumsByArtist[artist, default: 0] <= limit else { return nil }
            return Album(id: id, title: dto.name, artistName: dto.artistName, artistID: dto.artistIDs?.first,
                         artwork: Artwork(imageID: dto.imageID, releaseID: dto.imageReleaseID, albumID: id))
        }
        
        let facts = try await albumFacts(ids: albums.map(\.id))
        for index in albums.indices {
            guard let fact = facts[albums[index].id] else { continue }
            albums[index].year = fact.album?.date.year
            albums[index].genres = fact.genres
        }
        return albums
    }
    
    func topAlbums(artistID: String) async throws -> [Album] {
        let response: [ListenBrainzDTO.AlbumFacts] = try await api.get("popularity/top-release-groups-for-artist/\(artistID)")
        return response.prefix(50).compactMap { dto in
            guard let id = dto.id, let title = dto.album?.name else { return nil }
            return Album(id: id, title: title, artistName: dto.artist?.name ?? "", artistID: artistID,
                         year: dto.album?.date.year,
                         artwork: Artwork(imageID: dto.album?.imageID, releaseID: dto.album?.imageReleaseID, albumID: id),
                         genres: dto.genres)
        }
    }
    
    func topTracks(artistID: String) async throws -> [Track] {
        let response: [ListenBrainzDTO.TopRecording] = try await api.get("popularity/top-recordings-for-artist/\(artistID)")
        return response.prefix(50).map { dto in
            Track(id: dto.id, title: dto.name, artistName: dto.artistName, albumTitle: dto.albumName,
                  duration: dto.length.map { .milliseconds($0) },
                  artwork: Artwork(imageID: dto.imageID, releaseID: dto.imageReleaseID, albumID: nil))
        }
    }
    
    /// Number of listeners for each ID.
    func listeners(_ kind: Kind, ids: [String]) async throws -> [String: Int] {
        guard !ids.isEmpty else { return [:] }
        let response: [ListenBrainzDTO.Popularity] = try await api.post("popularity/\(kind.rawValue)", body: [kind.bodyKey: ids])
        return Dictionary(response.map { ($0.id, $0.listeners ?? 0) }, uniquingKeysWith: max)
    }
    
    private func albumFacts(ids: [String]) async throws -> [String: ListenBrainzDTO.AlbumFacts] {
        var facts: [String: ListenBrainzDTO.AlbumFacts] = [:]
        // IDs travel in the URL, so keep each request short.
        for start in stride(from: 0, to: ids.count, by: 50) {
            let batch = ids[start..<min(start + 50, ids.count)]
            let response: [String: ListenBrainzDTO.AlbumFacts] = try await api.get("metadata/release_group/", query: [
                URLQueryItem(name: "release_group_mbids", value: batch.joined(separator: ",")),
                URLQueryItem(name: "inc", value: "artist tag release")
            ])
            facts.merge(response) { first, _ in first }
        }
        return facts
    }
}

private extension Artwork {
    init?(imageID: Int?, releaseID: String?, albumID: String?) {
        if let imageID, let releaseID {
            self = .image(releaseID: releaseID, imageID: imageID)
        } else if let albumID {
            self = .albumFront(albumID: albumID)
        } else {
            return nil
        }
    }
}

private extension ListenBrainzDTO.AlbumFacts {
    /// The album's own genres, or the artist's when nobody has tagged the album.
    var genres: [String] {
        func names(_ tags: [Tag]?) -> [String] {
            var seen = Set<String>()
            return (tags ?? []).filter { $0.genreID != nil }
                .sorted { ($0.count ?? 0) > ($1.count ?? 0) }
                .map(\.name)
                .filter { seen.insert($0).inserted }
        }
        let own = names(tags?.album)
        return Array((own.isEmpty ? names(tags?.artist) : own).prefix(5))
    }
}
