//
//  MusicBrainzClient.swift
//  MusicLast
//

import Foundation

/// Search, artist facts and track lists.
struct MusicBrainzClient: Sendable {
    /// A search result with how well it matches, from 0 to 100.
    struct Match<Item: Sendable>: Sendable {
        var item: Item
        var score: Int
    }
    
    let api: APIClient
    
    func searchAlbums(_ text: String) async throws -> [Match<Album>] {
        let response: MusicBrainzDTO.ReleaseGroupSearch = try await api.get("release-group", query: search(text, limit: 50))
        return response.releaseGroups
            .filter { ["Album", "EP"].contains($0.primaryType) }
            .map { Match(item: Album($0), score: $0.score ?? 0) }
    }
    
    func searchArtists(_ text: String) async throws -> [Match<Artist>] {
        let response: MusicBrainzDTO.ArtistSearch = try await api.get("artist", query: search(text, limit: 30))
        return response.artists.map { Match(item: Artist($0), score: $0.score ?? 0) }
    }
    
    func searchTracks(_ text: String) async throws -> [Match<Track>] {
        let response: MusicBrainzDTO.RecordingSearch = try await api.get("recording", query: search(text, limit: 50))
        return response.recordings.map { Match(item: Track($0), score: $0.score ?? 0) }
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
    
    /// `dismax` makes the server treat the text as plain words, so user input needs no escaping.
    private func search(_ text: String, limit: Int) -> [URLQueryItem] {
        [URLQueryItem(name: "query", value: text), URLQueryItem(name: "dismax", value: "true"),
         URLQueryItem(name: "limit", value: String(limit)), json]
    }
}

// MARK: - Mapping

private extension Album {
    init(_ dto: MusicBrainzDTO.ReleaseGroup) {
        self.init(id: dto.id, title: dto.title,
                  artistName: dto.artistCredit?.displayName ?? "",
                  artistID: dto.artistCredit?.first?.artist?.id,
                  year: dto.firstReleaseDate.year,
                  artwork: .albumFront(albumID: dto.id))
    }
}

private extension Artist {
    init(_ dto: MusicBrainzDTO.Artist) {
        self.init(id: dto.id, name: dto.name, summary: dto.disambiguation.nonEmpty,
                  country: dto.area?.name ?? dto.country)
    }
}

private extension Track {
    init(_ dto: MusicBrainzDTO.Recording) {
        let release = dto.releases?.first
        self.init(id: dto.id, title: dto.title, artistName: dto.artistCredit?.displayName ?? "",
                  albumTitle: release?.title, duration: dto.length.map { .milliseconds($0) },
                  artwork: release?.releaseGroup.map { .albumFront(albumID: $0.id) })
    }
}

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
    
    var nonEmpty: String? {
        guard let self, !self.isEmpty else { return nil }
        return self
    }
}
