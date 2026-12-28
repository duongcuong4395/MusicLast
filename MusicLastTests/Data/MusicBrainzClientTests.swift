import Foundation
import Testing
@testable import MusicLast

struct MusicBrainzClientTests {
    private func client(_ fixture: String) -> (MusicBrainzClient, StubTransport) {
        let transport = StubTransport { _, _ in .fixture(fixture) }
        return (MusicBrainzClient(api: .test(transport)), transport)
    }
    
    private let kindOfBlue = CoverQuery(appleAlbumID: "300865074", albumTitle: "Kind of Blue (Legacy Edition)", artistName: "Miles Davis")
    private let unknown = CoverQuery(appleAlbumID: "1", albumTitle: "Kind of Blue", artistName: "Somebody Else")
    
    @Test func findsAnArtistByApplesID() async throws {
        let (client, transport) = client("mb-artist-links")
        #expect(try await client.artistID(appleArtistID: "79798") == "2944824d-4c26-476f-a981-be849081942f")
        let request = try #require(await transport.requests.first)
        #expect(request.queryValue("inc") == "artist-rels")
        #expect(request.url?.query()?.contains("music.apple.com/us/artist/79798") == true)
        #expect(request.url?.query()?.contains("itunes.apple.com/us/artist/id79798") == true)
    }
    
    @Test func anArtistWithoutALinkIsNotFound() async throws {
        let client = MusicBrainzClient(api: .test(StubTransport { _, _ in .json(#"{"urls": []}"#) }))
        await #expect(throws: MusicServiceError.notFound) { try await client.artistID(appleArtistID: "1") }
    }
    
    @Test func findsCoversByLink() async throws {
        let (client, transport) = client("mb-album-links")
        let covers = try await client.linkedCovers(for: [kindOfBlue, unknown])
        #expect(covers == [kindOfBlue: .releaseFront(releaseID: "4c5c46ae-cc25-4528-a4df-740e6b2990c5")])
        #expect(await transport.requests.count == 1)
    }
    
    @Test func findsCoversByTitleAndArtist() async throws {
        let (client, transport) = client("mb-album-matches")
        let covers = try await client.matchingCovers(for: [kindOfBlue, unknown])
        #expect(covers == [kindOfBlue: .albumFront(albumID: "8e8a594f-2175-38c7-a871-abb68ec363e7")])
        let query = try #require(await transport.requests.first?.queryValue("query"))
        #expect(query.hasPrefix(#"(releasegroup:"Kind of Blue" AND artist:"Miles Davis") OR "#))
    }
    
    @Test func prefersTheAlbumToItsTitleSong() async throws {
        let client = MusicBrainzClient(api: .test(StubTransport { _, _ in .json("""
            {"release-groups": [
              {"id": "song", "title": "Hello", "primary-type": "Single", "artist-credit": [{"name": "A"}]},
              {"id": "album", "title": "Hello", "primary-type": "Album", "artist-credit": [{"name": "A"}]}]}
            """) }))
        let query = CoverQuery(albumTitle: #"Hello "live""#, artistName: "A"), plain = CoverQuery(albumTitle: "Hello", artistName: "A")
        #expect(try await client.matchingCovers(for: [query, plain]) == [plain: .albumFront(albumID: "album")])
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
        let transport = StubTransport { _, _ in .json(#"{"id": "1", "life-span": {"begin": "1999", "ended": false}}"#) }
        #expect(try await MusicBrainzClient(api: .test(transport)).artistDetail(id: "1").activeYears == "1999 – present")
    }
    
    @Test func joinsSeveralArtists() async throws {
        let credit = [MusicBrainzDTO.ArtistCredit(name: "A", joinphrase: " feat. "), .init(name: "B")]
        #expect(credit.displayName == "A feat. B")
    }
}
