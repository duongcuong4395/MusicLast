import Foundation
import Testing
@testable import MusicLast

@MainActor
struct SearchViewModelTests {
    @Test func searchesOnceAfterTypingStops() async throws {
        let calls = Recorder()
        let model = SearchViewModel(service: StubMusicService(onSearchAlbums: { text in
            await calls.add(text)
            return [.sample(text)]
        }), typingDelay: .milliseconds(100))
        for text in ["j", "ja", "jaz", "jazz", "jazz "] { model.text = text }
        #expect(model.albums.state == .loading)
        try await eventually { model.albums.state == .loaded }
        #expect(await calls.values == ["jazz"])
        #expect(model.albums.items.map(\.id) == ["jazz"])
    }
    
    @Test func searchesOnlyTheVisibleScope() async throws {
        let calls = Recorder()
        let model = SearchViewModel(service: StubMusicService(
            onSearchAlbums: { _ in await calls.add("album"); return [] },
            onSearchArtists: { _ in await calls.add("artist"); return [Artist(id: "1", name: "A")] },
            onSearchTracks: { _ in await calls.add("track"); return [] }
        ), typingDelay: .zero)
        model.text = "jazz"
        try await eventually { model.albums.state == .empty }
        #expect(await calls.values == ["album"])
        model.scope = .artist
        try await eventually { model.artists.state == .loaded }
        model.scope = .album
        model.scope = .track
        try await eventually { model.tracks.state == .empty }
        #expect(await calls.values == ["album", "artist", "track"])
    }
    
    @Test func saysWhatTheVisibleSearchFound() async throws {
        let model = SearchViewModel(service: StubMusicService(
            onSearchAlbums: { _ in [.sample("a")] },
            onSearchArtists: { _ in [Artist(id: "1", name: "A"), Artist(id: "2", name: "B")] },
            onSearchTracks: { _ in [] }
        ), typingDelay: .zero)
        #expect(model.resultSummary == nil)
        model.text = "jazz"
        #expect(model.resultSummary == nil)
        try await eventually { model.resultSummary == "1 album found" }
        model.scope = .artist
        try await eventually { model.resultSummary == "2 artists found" }
        model.scope = .track
        try await eventually { model.resultSummary == "No tracks found" }
    }
    
    @Test func anOldAnswerNeverReplacesANewerOne() async throws {
        let slow = Gate(), started = Recorder(), finished = Recorder()
        let model = SearchViewModel(service: StubMusicService(onSearchAlbums: { text in
            await started.add(text)
            if text == "old" { await slow.wait() }
            await finished.add(text)
            return [.sample(text)]
        }), typingDelay: .zero)
        model.text = "old"
        try await eventually { await started.values == ["old"] }
        model.text = "new"
        try await eventually { model.albums.state == .loaded }
        await slow.open()
        try await eventually { await finished.values.count == 2 }
        try await Task.sleep(for: .milliseconds(50))
        #expect(model.albums.items.map(\.id) == ["new"])
        #expect(model.albums.state == .loaded)
    }
    
    @Test func showsAnErrorAndRecoversOnRetry() async throws {
        let calls = Recorder()
        let model = SearchViewModel(service: StubMusicService(onSearchAlbums: { text in
            await calls.add(text)
            if await calls.values.count == 1 { throw MusicServiceError.offline }
            return [.sample(text)]
        }), typingDelay: .zero)
        model.text = "jazz"
        try await eventually { model.albums.state == .failed(MusicServiceError.offline.message) }
        #expect(model.albums.items.isEmpty)
        model.albums.retry()
        try await eventually { model.albums.state == .loaded }
        #expect(await calls.values == ["jazz", "jazz"])
    }
    
    @Test func showsResultsBeforeTheirCovers() async throws {
        let gate = Gate(), asked = Recorder()
        let model = SearchViewModel(service: StubMusicService(
            onSearchAlbums: { _ in [.sample("a"), .sample("b"), .sample("c")] },
            onCovers: { queries, method in
                await asked.add("\(method):\(queries.map(\.albumTitle).joined())")
                await gate.wait()
                let found = method == .appleLink ? "a" : "b"
                return Dictionary(uniqueKeysWithValues: queries.filter { $0.albumTitle == found }
                    .map { ($0, .albumFront(albumID: found)) })
            }
        ), typingDelay: .zero)
        model.text = "jazz"
        try await eventually { model.albums.state == .loaded }
        #expect(model.albums.items.allSatisfy { $0.artwork == nil })
        await gate.open()
        try await eventually { model.albums.items.compactMap(\.artwork).count == 2 }
        #expect(model.albums.items.map(\.id) == ["a", "b", "c"])
        // The second step asks only for what the first did not find.
        #expect(await asked.values == ["appleLink:abc", "name:bc"])
    }
    
    @Test func resultsStayWhenCoversFail() async throws {
        let asked = Recorder()
        let model = SearchViewModel(service: StubMusicService(
            onSearchAlbums: { [.sample($0)] },
            onCovers: { _, _ in await asked.add(); throw MusicServiceError.busy }
        ), typingDelay: .zero)
        model.text = "jazz"
        try await eventually { await asked.values.count == 2 }
        #expect(model.albums.state == .loaded)
        #expect(model.albums.items.map(\.id) == ["jazz"])
    }
    
    @Test func coversContinueAfterComingBackToAScope() async throws {
        let calls = Recorder()
        let model = SearchViewModel(service: StubMusicService(
            onSearchAlbums: { [.sample($0)] },
            onCovers: { queries, _ in
                await calls.add()
                if await calls.values.count == 1 { try await Task.sleep(for: .seconds(60)) }
                return [queries[0]: .albumFront(albumID: "x")]
            }
        ), typingDelay: .zero)
        model.text = "jazz"
        try await eventually { await calls.values.count == 1 }
        model.scope = .artist
        #expect(model.albums.state == .loaded)
        model.scope = .album
        try await eventually { model.albums.items.first?.artwork != nil }
    }
    
    @Test func leavingAScopeCancelsItsSearch() async throws {
        let calls = Recorder(), cancelled = Recorder()
        let model = SearchViewModel(service: StubMusicService(
            onSearchAlbums: { text in
                await calls.add(text)
                guard await calls.values.count == 1 else { return [.sample(text)] }
                do {
                    try await Task.sleep(for: .seconds(60))
                } catch {
                    await cancelled.add(text)
                    throw error
                }
                return []
            },
            onSearchArtists: { _ in [Artist(id: "1", name: "A")] }
        ), typingDelay: .zero)
        model.text = "jazz"
        try await eventually { await calls.values == ["jazz"] }
        model.scope = .artist
        try await eventually { await cancelled.values == ["jazz"] }
        try await eventually { model.artists.state == .loaded }
        #expect(model.albums.state == .idle)
        
        // Coming back searches again, and does not touch what the other scope already has.
        model.scope = .album
        try await eventually { model.albums.state == .loaded }
        #expect(model.artists.state == .loaded)
    }
    
    @Test func clearingTheTextStopsTheSearch() async throws {
        let calls = Recorder()
        let model = SearchViewModel(service: StubMusicService(onSearchAlbums: { text in
            await calls.add(text)
            return []
        }), typingDelay: .milliseconds(50))
        model.text = "jazz"
        model.text = "  "
        #expect(model.albums.state == .idle)
        try await Task.sleep(for: .milliseconds(150))
        #expect(await calls.values.isEmpty)
        #expect(model.albums.state == .idle)
    }
}
