import Foundation
import Testing
@testable import MusicLast

struct ListenBrainzClientTests {
    @Test func popularAlbumsLimitEachArtist() async throws {
        let transport = StubTransport { _, _ in .fixture("lb-sitewide-release-groups") }
        let albums = try await ListenBrainzClient(api: .test(transport)).popularAlbums()
        // The recorded answer has three albums by BTS.
        #expect(albums.map(\.title) == ["ARIRANG", "WINGS", "D‐DAY", "GOLDEN"])
        #expect(albums[0].artwork == .image(releaseID: "2f9b427d-cc6e-4465-9f70-9d2109381db0", imageID: 44_649_429_843))
        #expect(await transport.requests.count == 1)
    }
    
    @Test func factsComeInBatches() async throws {
        let transport = StubTransport { _, _ in .fixture("lb-release-group-metadata") }
        let facts = try await ListenBrainzClient(api: .test(transport)).facts(albumIDs: (1...60).map(String.init))
        #expect(facts.values.contains { $0.year == "2026" && Set($0.genres) == ["pop", "pop rap", "k-pop"] })
        let sizes = await transport.requests.map { $0.queryValue("release_group_mbids")?.split(separator: ",").count }
        #expect(sizes == [50, 10])
    }
    
    @Test func genresComeFromTheArtistWhenTheAlbumHasNone() async throws {
        let transport = StubTransport { _, _ in .json("""
            {"1": {"tag": {"release_group": [{"tag": "seen live", "count": 9}],
                           "artist": [{"tag": "jazz", "count": 1, "genre_mbid": "j"}, {"tag": "blues", "count": 4, "genre_mbid": "b"}]}}}
            """) }
        let facts = try await ListenBrainzClient(api: .test(transport)).facts(albumIDs: ["1"])
        #expect(facts == ["1": AlbumFacts(year: nil, genres: ["blues", "jazz"])])
    }
}
