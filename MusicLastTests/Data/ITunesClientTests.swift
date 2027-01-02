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
    
    @Test func addsPreviewsToTheTracksOfAnotherSource() async throws {
        let (client, transport) = client("it-album-tracks")
        let album = Album(id: "mb", title: "Kind of Blue (Legacy Edition)", artistName: "Miles Davis")
        // MusicBrainz writes "Blue in Green", the store "Blue In Green".
        let tracks = ["Blue in Green", "Unknown"].map { Track(id: $0, title: $0, artistName: "") }
        let edition = try #require(try await client.edition(of: album, with: tracks))
        #expect(edition.tracks.map(\.id) == ["Blue in Green", "Unknown"])
        #expect(edition.tracks[0].previewURL?.host() == "audio-ssl.itunes.apple.com")
        #expect(edition.tracks[0].webURL?.host() == "music.apple.com" && edition.webURL?.host() == "music.apple.com")
        #expect(edition.tracks[1].previewURL == nil)
        #expect(await transport.requests.first?.queryValue("entity") == "song")
    }
    
    @Test(arguments: [("Kind of Blue", "Someone Else"), ("Sketches of Spain", "Miles Davis")])
    func takesNoPreviewsFromAnotherAlbum(title: String, artist: String) async throws {
        let album = Album(id: "mb", title: title, artistName: artist)
        let track = Track(id: "1", title: "So What", artistName: "")
        #expect(try await client("it-album-tracks").0.edition(of: album, with: [track]) == nil)
    }
}
