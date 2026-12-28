//
//  MusicBrainzClient.swift
//  MusicLast
//

import Foundation

/// Artist facts, track lists, and which of its entries belong to an item in Apple's store.
struct MusicBrainzClient: Sendable {
    let api: APIClient
    
    /// Throws `notFound` when no artist links to this one.
    func artistID(appleArtistID id: String) async throws -> String {
        let links = try await links(to: Self.storePages("artist", id), include: "artist-rels")
        guard let artist = links.flatMap(\.relations).compactMap(\.artist).first else { throw MusicServiceError.notFound }
        return artist.id
    }
    
    /// Covers of albums whose page in Apple's store is linked here.
    func linkedCovers(for queries: [CoverQuery]) async throws -> [CoverQuery: Artwork] {
        let albumIDs = Set(queries.compactMap(\.appleAlbumID)).sorted()
        guard !albumIDs.isEmpty else { return [:] }
        // One request takes up to 100 pages, and each album has two addresses.
        let links = try await links(to: albumIDs.prefix(50).flatMap { Self.storePages("album", $0) }, include: "release-rels")
        var releases: [String: String] = [:]
        for link in links {
            guard let albumID = link.resource.firstMatch(of: /(\d+)$/).map({ String($0.1) }),
                  let release = link.relations.compactMap(\.release).first else { continue }
            releases[albumID] = release.id
        }
        return queries.reduce(into: [:]) { covers, query in
            covers[query] = query.appleAlbumID.flatMap { releases[$0] }.map { .releaseFront(releaseID: $0) }
        }
    }
    
    /// Covers of albums with the same title and artist, asked for in a single search.
    func matchingCovers(for queries: [CoverQuery]) async throws -> [CoverQuery: Artwork] {
        // The search travels in the URL, so keep it short.
        let queries = queries.prefix(25)
        func phrase(_ text: String) -> String {
            "\"" + text.replacing(/["\\]/, with: " ") + "\""
        }
        let terms = queries.map {
            "(releasegroup:\(phrase(AlbumMatching.plainTitle($0.albumTitle))) AND artist:\(phrase($0.artistName)))"
        }
        let response: MusicBrainzDTO.ReleaseGroupSearch = try await api.get("release-group", query: [
            URLQueryItem(name: "query", value: terms.joined(separator: " OR ")), URLQueryItem(name: "limit", value: "100"), json
        ])
        // An album and its title song share a name. The album is more likely to have a cover.
        let types = ["Album", "EP"]
        let sorted = types.flatMap { type in response.releaseGroups.filter { $0.primaryType == type } }
            + response.releaseGroups.filter { !types.contains($0.primaryType ?? "") }
        let candidates = sorted.map { (album: $0, key: AlbumMatching.key($0.title)) }
        return queries.reduce(into: [:]) { covers, query in
            let title = AlbumMatching.key(query.albumTitle)
            covers[query] = candidates.first {
                $0.key == title && AlbumMatching.isSameArtist($0.album.artistCredit?.displayName ?? "", query.artistName)
            }.map { .albumFront(albumID: $0.album.id) }
        }
    }
    
    /// Apple's store has moved, and links to both addresses are in use.
    private static func storePages(_ kind: String, _ id: String) -> [String] {
        ["https://music.apple.com/us/\(kind)/\(id)", "https://itunes.apple.com/us/\(kind)/id\(id)"]
    }
    
    private func links(to pages: [String], include: String) async throws -> [MusicBrainzDTO.Link] {
        let response: MusicBrainzDTO.LinkList = try await api.get("url", query: pages.map {
            URLQueryItem(name: "resource", value: $0)
        } + [URLQueryItem(name: "inc", value: include), json])
        return response.urls
    }
    
    func artistDetail(id: String) async throws -> ArtistDetail {
        let response: MusicBrainzDTO.Artist = try await api.get("artist/\(id)", query: [
            URLQueryItem(name: "inc", value: "genres url-rels"), json
        ])
        return ArtistDetail(response)
    }
    
    /// Track list of one edition of the album, preferring an official one.
    func tracks(albumID: String) async throws -> [Track] {
        func edition(_ extra: [URLQueryItem]) async throws -> MusicBrainzDTO.Release? {
            let response: MusicBrainzDTO.ReleaseList = try await api.get("release", query: [
                URLQueryItem(name: "release-group", value: albumID),
                URLQueryItem(name: "inc", value: "recordings artist-credits"),
                URLQueryItem(name: "limit", value: "1"), json
            ] + extra)
            return response.releases.first
        }
        var release = try await edition([URLQueryItem(name: "status", value: "official")])
        if release == nil {
            release = try await edition([])
        }
        return (release?.media ?? []).flatMap { $0.tracks ?? [] }.map {
            Track(id: $0.recording.id, title: $0.title, artistName: "", duration: $0.length.map { .milliseconds($0) })
        }
    }
    
    private var json: URLQueryItem {
        URLQueryItem(name: "fmt", value: "json")
    }
}

// MARK: - Mapping

private extension ArtistDetail {
    static let linkTitles = ["official homepage": "Website", "wikipedia": "Wikipedia", "youtube": "YouTube",
                             "bandcamp": "Bandcamp", "discogs": "Discogs"]
    
    init(_ dto: MusicBrainzDTO.Artist) {
        let genres = (dto.genres ?? []).sorted { ($0.count ?? 0) > ($1.count ?? 0) }.prefix(6).map(\.name)
        
        var seen = Set<String>()
        let links = (dto.relations ?? []).compactMap { relation -> ArtistLink? in
            guard relation.ended != true, let title = Self.linkTitles[relation.type],
                  let url = relation.url.flatMap({ URL(string: $0.resource) }),
                  seen.insert(title).inserted else { return nil }
            return ArtistLink(title: title, url: url)
        }
        
        var years: String?
        if let begin = dto.lifeSpan?.begin.year {
            years = "\(begin) – \(dto.lifeSpan?.end.year ?? (dto.lifeSpan?.ended == true ? "?" : "present"))"
        }
        self.init(genres: Array(genres), area: dto.area?.name, activeYears: years, links: links)
    }
}

extension String? {
    /// "1959-08-17" and "1959" both give "1959".
    var year: String? {
        guard let self, self.count >= 4 else { return nil }
        return String(self.prefix(4))
    }
}
