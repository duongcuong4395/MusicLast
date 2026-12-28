import Foundation
import Testing
@testable import MusicLast

@MainActor
struct ArtistDetailViewModelTests {
    @Test func onePartCanFailWhileTheOthersLoad() async throws {
        let calls = Recorder()
        let model = ArtistDetailViewModel(artist: Artist(id: "7", name: "A"), service: StubMusicService(
            onDetail: { artist in
                await calls.add(artist.id)
                if await calls.values.count == 1 { throw MusicServiceError.busy }
                return ArtistDetail(genres: ["jazz"], links: [])
            },
            onAlbumsBy: { [.sample($0.id)] }
        ))
        await model.load()
        try await eventually { model.albums.state == .loaded && model.tracks.state == .empty }
        #expect(model.albums.items.map(\.id) == ["7"])
        #expect(model.detail.state == .failed(MusicServiceError.busy.message))
        await model.loadDetail()
        #expect(model.detail.value?.genres == ["jazz"])
        await model.loadDetail()
        #expect(await calls.values.count == 2)
    }
    
    @Test func closingTheScreenStopsItsRequests() async throws {
        let started = Recorder(), cancelled = Recorder()
        let model = ArtistDetailViewModel(artist: Artist(id: "7", name: "A"), service: StubMusicService(
            onCovers: { _, _ in
                await started.add()
                do {
                    try await Task.sleep(for: .seconds(60))
                } catch {
                    await cancelled.add()
                    throw error
                }
                return [:]
            },
            onAlbumsBy: { [.sample($0.id)] }
        ))
        await model.load()
        try await eventually { await started.values.count == 1 }
        model.cancel()
        try await eventually { await cancelled.values.count == 1 }
        #expect(model.albums.state == .loaded)
    }
}
