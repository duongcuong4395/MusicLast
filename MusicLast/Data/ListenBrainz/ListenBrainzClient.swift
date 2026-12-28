//
//  ListenBrainzClient.swift
//  MusicLast
//

import Foundation

/// What people listen to, and facts about those albums. An artist's best known work needs a personal token,
/// which an app cannot keep secret, so it is not used.
struct ListenBrainzClient: Sendable {
    let api: APIClient
    
    /// Popular albums this month. Large fan communities can fill the chart, so each artist gets at most two.
    func popularAlbums(perArtist limit: Int = 2) async throws -> [Album] {
        let response: ListenBrainzDTO.SitewideAlbums = try await api.get("stats/sitewide/release-groups", query: [
            URLQueryItem(name: "range", value: "month"), URLQueryItem(name: "count", value: "100")
        ])
        var albumsByArtist: [String: Int] = [:]
        var seen = Set<String>()
        return response.payload.releaseGroups.compactMap { dto -> Album? in
            guard let id = dto.id, seen.insert(id).inserted else { return nil }
            let artist = dto.artistIDs?.first ?? dto.artistName
            albumsByArtist[artist, default: 0] += 1
            guard albumsByArtist[artist, default: 0] <= limit else { return nil }
            return Album(id: id, title: dto.name, artistName: dto.artistName,
                         artwork: Artwork(imageID: dto.imageID, releaseID: dto.imageReleaseID, albumID: id))
        }
    }
    
    /// Year and genres by album ID.
    func facts(albumIDs ids: [String]) async throws -> [String: AlbumFacts] {
        var facts: [String: AlbumFacts] = [:]
        // IDs travel in the URL, so keep each request short.
        for start in stride(from: 0, to: ids.count, by: 50) {
            let batch = ids[start..<min(start + 50, ids.count)]
            let response: [String: ListenBrainzDTO.AlbumFacts] = try await api.get("metadata/release_group/", query: [
                URLQueryItem(name: "release_group_mbids", value: batch.joined(separator: ",")),
                URLQueryItem(name: "inc", value: "artist tag release")
            ])
            facts.merge(response.mapValues { AlbumFacts(year: $0.album?.date.year, genres: $0.genres) }) { first, _ in first }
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
