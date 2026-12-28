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
            [{"release_group_mbid": "1", "release_group": {"name": "A"}, "artist": {"name": "B"},
              "tag": {"release_group": [{"tag": "seen live", "count": 9}],
                      "artist": [{"tag": "jazz", "count": 1, "genre_mbid": "j"}, {"tag": "blues", "count": 4, "genre_mbid": "b"}]}}]
            """) }
        let albums = try await ListenBrainzClient(api: .test(transport)).topAlbums(artistID: "x")
        #expect(albums.first?.genres == ["blues", "jazz"])
        #expect(albums.first?.artwork == .albumFront(albumID: "1"))
    }
    
    @Test func topAlbums() async throws {
        let transport = StubTransport { _, _ in .fixture("lb-top-release-groups") }
        let albums = try await ListenBrainzClient(api: .test(transport)).topAlbums(artistID: "x")
        #expect(albums.map(\.title) == ["Kind of Blue", "Bitches Brew", "Birth of the Cool"])
        #expect(albums[0].artistName == "Miles Davis" && albums[0].year == "1959")
    }
    
    @Test func topTracks() async throws {
        let transport = StubTransport { _, _ in .fixture("lb-top-recordings") }
        let tracks = try await ListenBrainzClient(api: .test(transport)).topTracks(artistID: "x")
        #expect(tracks.map(\.title) == ["So What", "Blue in Green", "All Blues"])
        #expect(tracks[0].albumTitle == "Kind of Blue")
    }
    
    @Test func listenerCounts() async throws {
        let transport = StubTransport { _, _ in .json("""
            [{"release_group_mbid": "a", "total_listen_count": 9, "total_user_count": 4},
             {"release_group_mbid": "b", "total_listen_count": null, "total_user_count": null}]
            """) }
        let client = ListenBrainzClient(api: .test(transport))
        #expect(try await client.listeners(.album, ids: ["a", "b"]) == ["a": 4, "b": 0])
        let request = try #require(await transport.requests.first)
        #expect(request.httpMethod == "POST")
        #expect(try JSONDecoder().decode([String: [String]].self, from: request.httpBody ?? Data()) == ["release_group_mbids": ["a", "b"]])
        #expect(try await client.listeners(.album, ids: []).isEmpty)
        #expect(await transport.requests.count == 1)
    }
}
