import Foundation
import Testing
@testable import MusicLast

struct CombinedMusicServiceTests {
    private func service(iTunes: StubTransport = StubTransport { _, _ in .status(500) },
                         musicBrainz: StubTransport = StubTransport { _, _ in .status(500) },
                         listenBrainz: StubTransport = StubTransport { _, _ in .status(500) }) -> CombinedMusicService {
        CombinedMusicService(iTunes: ITunesClient(api: .test(iTunes)), musicBrainz: MusicBrainzClient(api: .test(musicBrainz)),
                             listenBrainz: ListenBrainzClient(api: .test(listenBrainz)))
    }
    
    private let miles = Artist(id: "44984", name: "Miles Davis", genre: "Jazz", webURL: URL(string: "https://music.apple.com/a"))
    
    /// MusicBrainz as it answers for a known artist.
    private static func musicBrainz(_ request: URLRequest, _ index: Int) -> StubTransport.Reply {
        .fixture(request.url!.path().hasSuffix("/url") ? "mb-artist-links" : "mb-artist")
    }
    
    @Test func asksOnceForTheSameSearch() async throws {
        let albums = StubTransport { _, _ in .fixture("it-album-search") }
        let service = service(iTunes: albums)
        _ = try await service.searchAlbums("Thriller")
        _ = try await service.searchAlbums("thriller")
        #expect(await albums.requests.count == 1)
    }
    
    @Test func reportsASearchThatKeepsFailing() async throws {
        let service = service(iTunes: StubTransport { _, _ in .status(503) })
        await #expect(throws: MusicServiceError.busy) { try await service.searchArtists("x") }
    }
    
    @Test func anArtistsFactsComeFromMusicBrainz() async throws {
        let musicBrainz = StubTransport(Self.musicBrainz)
        let service = service(musicBrainz: musicBrainz)
        let detail = try await service.detail(of: miles)
        #expect(detail.activeYears == "1926 – 1991")
        #expect(detail.links.first?.title == "Apple Music")
        _ = try await service.detail(of: miles)
        // One request to find the artist, one for the facts.
        #expect(await musicBrainz.requests.count == 2)
    }
    
    @Test func anArtistMusicBrainzDoesNotLinkToStillHasAPage() async throws {
        let detail = try await service(musicBrainz: StubTransport { _, _ in .json(#"{"urls": []}"#) }).detail(of: miles)
        #expect(detail.genres == ["Jazz"] && detail.links.map(\.title) == ["Apple Music"])
    }
    
    @Test func anArtistsWorkDoesNotNeedMusicBrainz() async throws {
        let musicBrainz = StubTransport { _, _ in .status(503) }
        let albums = service(iTunes: StubTransport { _, _ in .fixture("it-album-search") }, musicBrainz: musicBrainz)
        #expect(try await albums.albums(by: miles).first?.source == .iTunes)
        let tracks = service(iTunes: StubTransport { _, _ in .fixture("it-album-tracks") }, musicBrainz: musicBrainz)
        #expect(try await tracks.tracks(by: miles).count == 5)
        #expect(await musicBrainz.requests.isEmpty)
    }
    
    @Test func factsReportABusyServiceSoTheUserCanRetry() async throws {
        let service = service(musicBrainz: StubTransport { _, _ in .status(503) })
        await #expect(throws: MusicServiceError.busy) { try await service.detail(of: miles) }
    }
    
    @Test func eachSourceKnowsTheTracksOfItsAlbums() async throws {
        let store = StubTransport { _, _ in .fixture("it-album-tracks") }, open = StubTransport { _, _ in .fixture("mb-release-tracks") }
        let service = service(iTunes: store, musicBrainz: open)
        var album = Album.sample("1")
        #expect(try await service.tracks(of: album).count == 5)
        #expect(await open.requests.count == 1)
        #expect(await store.requests.isEmpty)
        album = Album(id: "2", title: "", artistName: "", source: .iTunes)
        #expect(try await service.tracks(of: album).count == 5)
        #expect(await open.requests.count == 1)
        #expect(await store.requests.count == 1)
    }
    
    @Test func treatsApplesRefusalAsBusy() async throws {
        let transport = StubTransport { _, index in index == 0 ? .status(403) : .json(#"{"results": []}"#) }
        var api = APIClient.test(transport)
        api.busyStatuses = [403]
        #expect(try await ITunesClient(api: api).searchAlbums("x").isEmpty)
        #expect(await transport.requests.count == 2)
    }
    
    @Test func remembersThatTheStoreDoesNotHaveAnAlbum() async throws {
        let store = StubTransport { _, _ in .json(#"{"results": []}"#) }
        let service = service(iTunes: store)
        for _ in 1...2 { #expect(try await service.storeEdition(of: .sample("a"), with: []) == nil) }
        #expect(await store.requests.count == 1)
    }
}
