import Foundation
import Testing
@testable import MusicLast

struct ITunesClientTests {
    private func client(_ fixture: String) -> (ITunesClient, StubTransport) {
        let transport = StubTransport { _, _ in .fixture(fixture) }
        return (ITunesClient(api: .test(transport)), transport)
    }
    
    @Test func albumSearchLeavesOutSinglesAndOtherEditions() async throws {
        let (client, transport) = client("it-album-search")
        let albums = try await client.searchAlbums("thriller")
        #expect(albums.map(\.title) == ["Thriller", "Thriller 40"])
        #expect(albums[0].artistName == "Michael Jackson" && albums[0].year == "1982")
        #expect(albums[0].source == .iTunes && albums[0].webURL?.host() == "music.apple.com")
        #expect(albums[0].artwork == nil)
        let request = try #require(await transport.requests.first)
        #expect(request.url?.path() == "/api/search")
        #expect(request.queryValue("term") == "thriller" && request.queryValue("entity") == "album")
    }
    
    @Test func showsSinglesWhenThereIsNothingElse() async throws {
        let transport = StubTransport { _, _ in .json("""
            {"results": [{"wrapperType": "collection", "collectionId": 1, "collectionName": "A - Single", "artistName": "B"}]}
            """) }
        #expect(try await ITunesClient(api: .test(transport)).searchAlbums("a").map(\.title) == ["A - Single"])
    }
    
    @Test func artistSearchKeepsNamesakesApart() async throws {
        let artists = try await client("it-artist-search").0.searchArtists("adele")
        // The recorded answer lists Adele twice as Pop.
        #expect(artists.map { "\($0.name) \($0.genre ?? "")" }
            == ["Adele Pop", "Adele Christian", "Adele Hip-Hop/Rap", "Adele Techno", "Adele Roberts Pop"])
        #expect(artists[0].id == "262836961")
    }
    
    @Test func trackSearch() async throws {
        let tracks = try await client("it-song-search").0.searchTracks("creep")
        let track = try #require(tracks.first)
        #expect(track.title == "Creep (Acoustic)" && track.artistName == "Radiohead")
        #expect(track.duration == .milliseconds(258_640))
        #expect(track.coverQuery == CoverQuery(appleAlbumID: "1679849414", albumTitle: "Creep - EP", artistName: "Radiohead"))
    }
    
    @Test func trackListLeavesOutTheAlbumItself() async throws {
        let (client, transport) = client("it-album-tracks")
        let tracks = try await client.tracks(albumID: "268443092")
        #expect(tracks.count == 5 && tracks.first?.title == "So What")
        #expect(await transport.requests.first?.url?.path() == "/api/lookup")
    }
}
