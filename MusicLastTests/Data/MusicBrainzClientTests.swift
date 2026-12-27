import Foundation
import Testing
@testable import MusicLast

struct MusicBrainzClientTests {
    private func client(_ fixture: String) -> (MusicBrainzClient, StubTransport) {
        let transport = StubTransport { _, _ in .fixture(fixture) }
        return (MusicBrainzClient(api: .test(transport)), transport)
    }
    
    @Test func albumSearchKeepsAlbumsAndEPs() async throws {
        let (client, transport) = client("mb-release-group-search")
        let matches = try await client.searchAlbums("kind of blue")
        // The recorded answer has six items. One of them is a single.
        #expect(matches.count == 5)
        let album = try #require(matches.map(\.item).first { $0.artistName == "Miles Davis" })
        #expect(album.title == "Kind of Blue")
        #expect(album.year == "1959")
        #expect(album.artistID == "561d854a-6a28-4aa7-8c99-323e6ce46c2a")
        #expect(album.artwork == .albumFront(albumID: album.id))
        let request = try #require(await transport.requests.first)
        #expect(request.queryValue("query") == "kind of blue")
        #expect(request.queryValue("dismax") == "true")
        #expect(request.queryValue("fmt") == "json")
    }
    
    @Test func artistSearch() async throws {
        let matches = try await client("mb-artist-search").0.searchArtists("miles davis")
        #expect(matches.map(\.score) == [100, 73, 67])
        #expect(matches[0].item == Artist(id: "561d854a-6a28-4aa7-8c99-323e6ce46c2a", name: "Miles Davis",
                                          summary: "jazz trumpeter, bandleader, songwriter", country: "United States"))
        #expect(matches[2].item.summary == nil)
    }
    
    @Test func trackSearch() async throws {
        let track = try #require(try await client("mb-recording-search").0.searchTracks("so what").first?.item)
        #expect(track.title == "So What")
        #expect(track.artistName == "Miles Davis")
        #expect(track.albumTitle == "Smash Nostalgia Hits, Vol. 2")
        #expect(track.duration == .seconds(547))
        #expect(track.webURL?.absoluteString == "https://musicbrainz.org/recording/b1df41c8-68ff-4e22-b236-612f990b776f")
    }
    
    @Test func artistDetail() async throws {
        let detail = try await client("mb-artist").0.artistDetail(id: "x")
        #expect(detail.genres.prefix(4) == ["jazz", "jazz fusion", "cool jazz", "hard bop"])
        #expect(detail.area == "United States")
        #expect(detail.activeYears == "1926 – 1991")
        // One link per site, and none for sites the app does not name.
        #expect(detail.links.map(\.title) == ["Bandcamp", "Discogs", "Website", "YouTube"])
    }
    
    @Test func trackList() async throws {
        let (client, transport) = client("mb-release-tracks")
        let tracks = try await client.tracks(albumID: "album")
        #expect(tracks.map(\.title) == ["So What", "Freddie Freeloader", "Blue in Green", "All Blues", "Flamenco Sketches"])
        #expect(tracks[0].duration == .milliseconds(545_426))
        #expect(await transport.requests.count == 1)
    }
    
    @Test func trackListFallsBackToUnofficialEditions() async throws {
        let transport = StubTransport { request, _ in
            request.queryValue("status") == nil ? .fixture("mb-release-tracks") : .json(#"{"releases": []}"#)
        }
        let tracks = try await MusicBrainzClient(api: .test(transport)).tracks(albumID: "album")
        #expect(tracks.count == 5)
        #expect(await transport.requests.count == 2)
    }
    
    @Test func missingFieldsAreAccepted() async throws {
        let transport = StubTransport { request, _ in
            request.url!.path().hasSuffix("recording")
                ? .json(#"{"recordings": [{"id": "1", "title": "T", "length": null}]}"#)
                : .json(#"{"id": "1", "name": "N", "life-span": {"begin": "1999", "ended": false}}"#)
        }
        let client = MusicBrainzClient(api: .test(transport))
        let track = try #require(try await client.searchTracks("t").first?.item)
        #expect(track.duration == nil && track.artwork == nil && track.artistName.isEmpty)
        #expect(try await client.artistDetail(id: "1").activeYears == "1999 – present")
    }
    
    @Test func joinsSeveralArtists() async throws {
        let credit = [MusicBrainzDTO.ArtistCredit(name: "A", joinphrase: " feat. "), .init(name: "B")]
        #expect(credit.displayName == "A feat. B")
    }
}
