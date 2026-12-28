import Foundation
@testable import MusicLast

/// A `MusicService` whose answers each test decides.
struct StubMusicService: MusicService {
    var onPopularAlbums: @Sendable () async throws -> [Album] = { [] }
    var onFacts: @Sendable ([String]) async throws -> [String: AlbumFacts] = { _ in [:] }
    var onSearchAlbums: @Sendable (String) async throws -> [Album] = { _ in [] }
    var onSearchArtists: @Sendable (String) async throws -> [Artist] = { _ in [] }
    var onSearchTracks: @Sendable (String) async throws -> [Track] = { _ in [] }
    var onArtistDetail: @Sendable (String) async throws -> ArtistDetail = { _ in ArtistDetail(genres: [], links: []) }
    var onTopAlbums: @Sendable (String) async throws -> [Album] = { _ in [] }
    var onTopTracks: @Sendable (String) async throws -> [Track] = { _ in [] }
    var onTracks: @Sendable (String) async throws -> [Track] = { _ in [] }
    
    func popularAlbums() async throws -> [Album] { try await onPopularAlbums() }
    func facts(albumIDs: [String]) async throws -> [String: AlbumFacts] { try await onFacts(albumIDs) }
    func searchAlbums(_ text: String) async throws -> [Album] { try await onSearchAlbums(text) }
    func searchArtists(_ text: String) async throws -> [Artist] { try await onSearchArtists(text) }
    func searchTracks(_ text: String) async throws -> [Track] { try await onSearchTracks(text) }
    func artistDetail(id: String) async throws -> ArtistDetail { try await onArtistDetail(id) }
    func topAlbums(artistID: String) async throws -> [Album] { try await onTopAlbums(artistID) }
    func topTracks(artistID: String) async throws -> [Track] { try await onTopTracks(artistID) }
    func tracks(albumID: String) async throws -> [Track] { try await onTracks(albumID) }
}

extension Album {
    static func sample(_ id: String, genres: [String] = []) -> Album {
        Album(id: id, title: id, artistName: "Artist", genres: genres)
    }
}

/// Counts calls and keeps their arguments, from any thread.
actor Recorder {
    private(set) var values: [String] = []
    func add(_ value: String = "") { values.append(value) }
}

/// Lets a test decide when a pending call finishes.
actor Gate {
    private var isOpen = false
    private var waiting: [CheckedContinuation<Void, Never>] = []
    
    func wait() async {
        if isOpen { return }
        await withCheckedContinuation { waiting.append($0) }
    }
    
    func open() {
        isOpen = true
        waiting.forEach { $0.resume() }
        waiting = []
    }
}

struct TimedOut: Error {}

/// Waits until the condition holds. Fails the test after five seconds.
@MainActor
func eventually(_ condition: @MainActor () async -> Bool) async throws {
    let deadline = ContinuousClock.now + .seconds(5)
    while await !condition() {
        if ContinuousClock.now > deadline { throw TimedOut() }
        try await Task.sleep(for: .milliseconds(5))
    }
}
