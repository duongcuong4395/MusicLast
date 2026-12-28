//
//  SearchViewModel.swift
//  MusicLast
//

import Foundation

enum SearchScope: CaseIterable, Sendable {
    case album
    case artist
    case track
}

@MainActor
@Observable
final class SearchViewModel {
    var text = "" {
        didSet { textChanged(from: oldValue) }
    }
    
    var scope: SearchScope = .album {
        didSet {
            guard scope != oldValue else { return }
            cancelHiddenSearches()
            search()
        }
    }
    
    let albums = ListLoader<Album>()
    let artists = ListLoader<Artist>()
    let tracks = ListLoader<Track>()
    
    @ObservationIgnored private let service: any MusicService
    /// How long the user has to stop typing before a search is sent.
    @ObservationIgnored private let typingDelay: Duration
    
    init(service: any MusicService, typingDelay: Duration = .milliseconds(450)) {
        self.service = service
        self.typingDelay = typingDelay
    }
    
    var query: String {
        Self.query(from: text)
    }
    
    /// What the visible search came back with, for VoiceOver. Nil while there is nothing to say.
    var resultSummary: String? {
        switch scope {
        case .album: Self.summary(of: albums, one: "album", many: "albums")
        case .artist: Self.summary(of: artists, one: "artist", many: "artists")
        case .track: Self.summary(of: tracks, one: "track", many: "tracks")
        }
    }
    
    private static func summary<Item>(of list: ListLoader<Item>, one: String, many: String) -> String? {
        switch list.state {
        case .idle, .loading: nil
        case .loaded: "\(list.items.count) \(list.items.count == 1 ? one : many) found"
        case .empty: "No \(many) found"
        case .failed(let message): message
        }
    }
    
    private static func query(from text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private func textChanged(from oldText: String) {
        guard query != Self.query(from: oldText) else { return }
        if query.isEmpty {
            albums.reset()
            artists.reset()
            tracks.reset()
        } else {
            search(after: typingDelay)
        }
    }
    
    /// The services take only so many requests, so work for a scope nobody sees would hold up the visible one.
    private func cancelHiddenSearches() {
        if scope != .album { albums.cancel() }
        if scope != .artist { artists.cancel() }
        if scope != .track { tracks.cancel() }
    }
    
    /// Searches only the visible scope. The others load when the user opens them.
    private func search(after delay: Duration = .zero) {
        let query = query
        guard !query.isEmpty else { return }
        switch scope {
        case .album:
            albums.load(key: query, after: delay, steps: service.coverSteps()) { [service] in try await service.searchAlbums(query) }
        case .artist:
            artists.load(key: query, after: delay) { [service] in try await service.searchArtists(query) }
        case .track:
            tracks.load(key: query, after: delay, steps: service.coverSteps()) { [service] in try await service.searchTracks(query) }
        }
    }
}
