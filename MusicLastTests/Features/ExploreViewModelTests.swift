import Foundation
import Testing
@testable import MusicLast

@MainActor
struct ExploreViewModelTests {
    private let albums: [Album] = ["1", "2", "3", "4"].map { .sample($0) }
    private let facts = [
        "1": AlbumFacts(year: "1959", genres: ["pop", "rock"]), "2": AlbumFacts(genres: ["pop"]),
        "3": AlbumFacts(genres: ["rock", "pop"]), "4": AlbumFacts(genres: ["jazz"])
    ]
    
    @Test func sortsByGenreWithoutAnotherRequest() async throws {
        let calls = Recorder()
        let model = ExploreViewModel(service: StubMusicService(
            onPopularAlbums: { [albums] in await calls.add("chart"); return albums },
            onFacts: { [facts] _ in await calls.add("facts"); return facts }
        ))
        model.load()
        model.load()
        try await eventually { model.state == .loaded }
        await model.loadGenres()
        // Jazz has one album only, so it is not offered.
        #expect(model.genres == ["pop", "rock"])
        #expect(model.albums.first?.year == "1959")
        #expect(abs(model.hue(of: "pop") - model.hue(of: "rock")) > 0.2)
        #expect(model.albums(in: "rock").map(\.id) == ["1", "3"])
        model.load()
        await model.loadGenres()
        #expect(await calls.values == ["chart", "facts"])
    }
    
    @Test func showsAlbumsBeforeTheirGenres() async throws {
        let gate = Gate()
        let model = ExploreViewModel(service: StubMusicService(
            onPopularAlbums: { [albums] in albums },
            onFacts: { [facts] _ in await gate.wait(); return facts }
        ))
        await model.loadGenres()
        model.load()
        try await eventually { model.state == .loaded }
        let loading = Task { await model.loadGenres() }
        #expect(model.albums.count == 4)
        #expect(model.genres.isEmpty)
        await gate.open()
        await loading.value
        #expect(model.genres == ["pop", "rock"])
    }
    
    @Test func keepsTheAlbumsWhenGenresFailAndTriesAgainLater() async throws {
        let calls = Recorder()
        let model = ExploreViewModel(service: StubMusicService(
            onPopularAlbums: { [albums] in albums },
            onFacts: { [facts] _ in
                await calls.add()
                if await calls.values.count == 1 { throw MusicServiceError.busy }
                return facts
            }
        ))
        model.load()
        try await eventually { model.state == .loaded }
        await model.loadGenres()
        #expect(model.state == .loaded && model.albums.count == 4)
        #expect(model.genres.isEmpty)
        await model.loadGenres()
        #expect(model.genres == ["pop", "rock"])
    }
}
