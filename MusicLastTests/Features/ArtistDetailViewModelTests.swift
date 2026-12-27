import Foundation
import Testing
@testable import MusicLast

@MainActor
struct ArtistDetailViewModelTests {
    @Test func onePartCanFailWhileTheOthersLoad() async throws {
        let calls = Recorder()
        let model = ArtistDetailViewModel(artist: Artist(id: "7", name: "A"), service: StubMusicService(
            onArtistDetail: { id in
                await calls.add(id)
                if await calls.values.count == 1 { throw MusicServiceError.busy }
                return ArtistDetail(genres: ["jazz"], links: [])
            },
            onTopAlbums: { [.sample($0)] }
        ))
        await model.load()
        try await eventually { model.topAlbums.state == .loaded && model.topTracks.state == .empty }
        #expect(model.topAlbums.items.map(\.id) == ["7"])
        #expect(model.detail.state == .failed(MusicServiceError.busy.message))
        await model.loadDetail()
        #expect(model.detail.value?.genres == ["jazz"])
        await model.loadDetail()
        #expect(await calls.values.count == 2)
    }
}
