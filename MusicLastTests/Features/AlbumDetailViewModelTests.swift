import Foundation
import Testing
@testable import MusicLast

@MainActor
struct AlbumDetailViewModelTests {
    @Test func findsAMissingCoverWithoutHoldingUpTheTracks() async throws {
        let gate = Gate()
        let model = AlbumDetailViewModel(album: .sample("a"), service: StubMusicService(
            onCovers: { queries, _ in
                await gate.wait()
                return [queries[0]: .albumFront(albumID: "x")]
            },
            onTracks: { [Track(id: "1", title: $0.title, artistName: "")] }
        ))
        await model.load()
        #expect(model.tracks.value?.map(\.title) == ["a"])
        #expect(model.album.artwork == nil)
        await gate.open()
        try await eventually { model.album.artwork == .albumFront(albumID: "x") }
    }
    
    @Test func doesNotLookForACoverItHas() async throws {
        let asked = Recorder()
        var album = Album.sample("a")
        album.artwork = .albumFront(albumID: "a")
        let model = AlbumDetailViewModel(album: album, service: StubMusicService(onCovers: { _, _ in await asked.add(); return [:] }))
        await model.load()
        #expect(model.tracks.state == .loaded)
        #expect(await asked.values.isEmpty)
    }
}
