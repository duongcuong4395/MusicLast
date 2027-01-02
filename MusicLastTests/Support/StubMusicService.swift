import Foundation
@testable import MusicLast

/// A `MusicService` whose answers each test decides.
struct StubMusicService: MusicService {
    var onPopularAlbums: @Sendable () async throws -> [Album] = { [] }
    var onFacts: @Sendable ([String]) async throws -> [String: AlbumFacts] = { _ in [:] }
    var onSearchAlbums: @Sendable (String) async throws -> [Album] = { _ in [] }
    var onSearchArtists: @Sendable (String) async throws -> [Artist] = { _ in [] }
    var onSearchTracks: @Sendable (String) async throws -> [Track] = { _ in [] }
    var onCovers: @Sendable ([CoverQuery], CoverMethod) async throws -> [CoverQuery: Artwork] = { _, _ in [:] }
    var onDetail: @Sendable (Artist) async throws -> ArtistDetail = { _ in ArtistDetail(genres: [], links: []) }
    var onAlbumsBy: @Sendable (Artist) async throws -> [Album] = { _ in [] }
    var onTracksBy: @Sendable (Artist) async throws -> [Track] = { _ in [] }
    var onTracks: @Sendable (Album) async throws -> [Track] = { _ in [] }
    var onStoreEdition: @Sendable (Album, [Track]) async throws -> StoreEdition? = { _, _ in nil }
    
    func popularAlbums() async throws -> [Album] { try await onPopularAlbums() }
    func facts(albumIDs: [String]) async throws -> [String: AlbumFacts] { try await onFacts(albumIDs) }
    func searchAlbums(_ text: String) async throws -> [Album] { try await onSearchAlbums(text) }
    func searchArtists(_ text: String) async throws -> [Artist] { try await onSearchArtists(text) }
    func searchTracks(_ text: String) async throws -> [Track] { try await onSearchTracks(text) }
    func covers(for queries: [CoverQuery], by method: CoverMethod) async throws -> [CoverQuery: Artwork] {
        try await onCovers(queries, method)
    }
    func detail(of artist: Artist) async throws -> ArtistDetail { try await onDetail(artist) }
    func albums(by artist: Artist) async throws -> [Album] { try await onAlbumsBy(artist) }
    func tracks(by artist: Artist) async throws -> [Track] { try await onTracksBy(artist) }
    func tracks(of album: Album) async throws -> [Track] { try await onTracks(album) }
    func storeEdition(of album: Album, with tracks: [Track]) async throws -> StoreEdition? { try await onStoreEdition(album, tracks) }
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

/// Waits until the condition holds. Fails the test after half a minute.
@MainActor
func eventually(_ condition: @MainActor () async -> Bool) async throws {
    let deadline = ContinuousClock.now + .seconds(30)
    while await !condition() {
        if ContinuousClock.now > deadline { throw TimedOut() }
        try await Task.sleep(for: .milliseconds(5))
    }
}
