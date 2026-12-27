import Foundation
import Testing
@testable import MusicLast

struct OpenMusicServiceTests {
    private func service(musicBrainz: StubTransport, listenBrainz: StubTransport) -> OpenMusicService {
        OpenMusicService(musicBrainz: MusicBrainzClient(api: .test(musicBrainz)),
                         listenBrainz: ListenBrainzClient(api: .test(listenBrainz)))
    }
    
    private let milesDavisAlbum = "8e8a594f-2175-38c7-a871-abb68ec363e7"
    
    @Test func putsTheBestKnownAlbumFirst() async throws {
        let id = milesDavisAlbum
        let albums = StubTransport { _, _ in .fixture("mb-release-group-search") }
        let popularity = StubTransport { _, _ in .json(#"[{"release_group_mbid": "\#(id)", "total_user_count": 15736}]"#) }
        let result = try await service(musicBrainz: albums, listenBrainz: popularity).searchAlbums("kind of blue")
        #expect(result.first?.id == id)
        #expect(result.count == 5)
    }
    
    @Test func keepsTheOriginalOrderWhenPopularityFails() async throws {
        let albums = StubTransport { _, _ in .fixture("mb-release-group-search") }
        let popularity = StubTransport { _, _ in .status(500) }
        let result = try await service(musicBrainz: albums, listenBrainz: popularity).searchAlbums("kind of blue")
        #expect(result.first?.artistName == "Swiss Blues Authority")
        #expect(result.count == 5)
    }
    
    @Test func doesNotWaitLongForPopularity() async throws {
        let id = milesDavisAlbum
        let albums = StubTransport { _, _ in .fixture("mb-release-group-search") }
        // Busy first, so the answer comes only after the client has waited to try again.
        let popularity = StubTransport { _, index in
            index == 0 ? .status(503) : .json(#"[{"release_group_mbid": "\#(id)", "total_user_count": 15736}]"#)
        }
        let gate = Gate()
        let service = OpenMusicService(
            musicBrainz: MusicBrainzClient(api: .test(albums)),
            listenBrainz: ListenBrainzClient(api: .test(popularity) { _ in await gate.wait() }),
            rankingLimit: .milliseconds(50)
        )
        let first = try await service.searchAlbums("kind of blue")
        #expect(first.first?.artistName == "Swiss Blues Authority")
        
        // The late answer is kept for the next search.
        await gate.open()
        try await eventually {
            (try? await service.searchAlbums("kind of blue"))?.first?.id == id
        }
        #expect(await albums.requests.count == 1)
        #expect(await popularity.requests.count == 2)
    }
    
    @Test func showsOneRecordingOfEachSong() async throws {
        let live = "b4b350d3-e54a-4478-a7aa-a7d624e27505"
        let songs = StubTransport { _, _ in .fixture("mb-recording-search") }
        let popularity = StubTransport { _, _ in .json(#"[{"recording_mbid": "\#(live)", "total_user_count": 900}]"#) }
        let result = try await service(musicBrainz: songs, listenBrainz: popularity).searchTracks("so what")
        #expect(result.map(\.id) == [live])
    }
    
    @Test func asksOnceForTheSameSearch() async throws {
        let albums = StubTransport { _, _ in .fixture("mb-release-group-search") }
        let service = service(musicBrainz: albums, listenBrainz: StubTransport { _, _ in .json("[]") })
        _ = try await service.searchAlbums("Kind of Blue")
        _ = try await service.searchAlbums("kind of blue")
        #expect(await albums.requests.count == 1)
    }
    
    @Test func reportsASearchThatKeepsFailing() async throws {
        let busy = StubTransport { _, _ in .status(503) }
        await #expect(throws: MusicServiceError.busy) {
            try await service(musicBrainz: busy, listenBrainz: busy).searchArtists("x")
        }
    }
}
