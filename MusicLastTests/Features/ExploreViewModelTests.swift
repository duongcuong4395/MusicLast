import Foundation
import Testing
@testable import MusicLast

@MainActor
struct ExploreViewModelTests {
    @Test func filtersByGenreWithoutAnotherRequest() async throws {
        let calls = Recorder()
        let model = ExploreViewModel(service: StubMusicService(onPopularAlbums: {
            await calls.add()
            return [.sample("1", genres: ["pop", "rock"]), .sample("2", genres: ["pop"]),
                    .sample("3", genres: ["rock", "pop"]), .sample("4", genres: ["jazz"])]
        }))
        model.load()
        model.load()
        try await eventually { model.state == .loaded }
        // Jazz has one album only, so it is not offered.
        #expect(model.genres == ["pop", "rock"])
        model.toggle("rock")
        #expect(model.albums.map(\.id) == ["1", "3"])
        model.toggle("rock")
        #expect(model.albums.count == 4)
        model.load()
        #expect(await calls.values.count == 1)
    }
}
