import Foundation
import Testing
@testable import MusicLast

@MainActor
struct AlbumDetailViewModelTests {
    @Test func findsAMissingCoverWithoutHoldingUpTheTracks() async throws {
        let gate = Gate()
        let model = AlbumDetailViewModel(album: .sample("a"), service: StubMusicService(
            onCovers: { queries, _ in
                await gate.wait()
                return [queries[0]: .albumFront(albumID: "x")]
            },
            onTracks: { [Track(id: "1", title: $0.title, artistName: "")] }
        ))
        await model.load()
        #expect(model.tracks.value?.map(\.title) == ["a"])
        #expect(model.album.artwork == nil)
        await gate.open()
        try await eventually { model.album.artwork == .albumFront(albumID: "x") }
    }
    
    @Test func doesNotLookForACoverItHas() async throws {
        let asked = Recorder()
        var album = Album.sample("a")
        album.artwork = .albumFront(albumID: "a")
        let model = AlbumDetailViewModel(album: album, service: StubMusicService(onCovers: { _, _ in await asked.add(); return [:] }))
        await model.load()
        #expect(model.tracks.state == .loaded)
        #expect(await asked.values.isEmpty)
    }
    
    @Test func addsPreviewsAndWhatThePlayerShows() async throws {
        let page = URL(string: "https://music.apple.com/a"), preview = URL(string: "https://example.org/a.m4a")
        let model = AlbumDetailViewModel(album: .sample("a"), service: StubMusicService(
            onTracks: { _ in [Track(id: "1", title: "One", artistName: "")] },
            onStoreEdition: { _, tracks in
                StoreEdition(webURL: page, tracks: tracks.map { var track = $0; track.previewURL = preview; return track })
            }
        ))
        await model.load()
        let track = try #require(model.trackList?.first)
        #expect(track.previewURL == preview && track.artistName == "Artist" && track.albumTitle == "a")
        #expect(model.album.webURL == page)
    }
    
    @Test func showsTheTracksWhenTheStoreDoesNotAnswer() async throws {
        let model = AlbumDetailViewModel(album: .sample("a"), service: StubMusicService(
            onTracks: { _ in [Track(id: "1", title: "One", artistName: "")] },
            onStoreEdition: { _, _ in throw MusicServiceError.busy }
        ))
        await model.load()
        #expect(model.trackList?.map(\.title) == ["One"] && model.tracks.state == .loaded)
    }
    
    @Test func doesNotAskTheStoreAgainAboutItsOwnAlbum() async throws {
        let asked = Recorder()
        let model = AlbumDetailViewModel(album: Album(id: "1", title: "a", artistName: "b", source: .iTunes), service: StubMusicService(
            onTracks: { _ in [Track(id: "1", title: "One", artistName: "b")] },
            onStoreEdition: { _, _ in await asked.add(); return nil }
        ))
        await model.load()
        #expect(await asked.values.isEmpty)
    }
    
    @Test func showsSavedTracksWithoutAConnection() async throws {
        let saved = [Track(id: "1", title: "One", artistName: "b")]
        for source in [Catalog.iTunes, .musicBrainz] {
            let model = AlbumDetailViewModel(album: Album(id: "1", title: "a", artistName: "b", source: source), savedTracks: saved,
                                             service: StubMusicService(onTracks: { _ in throw MusicServiceError.offline },
                                                                       onStoreEdition: { _, _ in throw MusicServiceError.offline }))
            #expect(model.trackList?.map(\.title) == ["One"])
            await model.load()
            #expect(model.trackList?.map(\.title) == ["One"])
        }
    }
    
    @Test func savedTracksGetTheirPreviewsWithoutMusicBrainz() async throws {
        let asked = Recorder(), preview = URL(string: "https://example.org/a.m4a")
        let model = AlbumDetailViewModel(album: .sample("a"), savedTracks: [Track(id: "1", title: "One", artistName: "")],
                                         service: StubMusicService(
            onTracks: { _ in await asked.add(); return [] },
            onStoreEdition: { _, tracks in
                StoreEdition(tracks: tracks.map { var track = $0; track.previewURL = preview; return track })
            }
        ))
        await model.load()
        #expect(model.trackList?.first?.previewURL == preview)
        #expect(await asked.values.isEmpty)
    }
}
