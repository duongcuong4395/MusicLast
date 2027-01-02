import Foundation
import SwiftData
import Testing
@testable import MusicLast

@MainActor
struct ShelfTests {
    private let container: ModelContainer
    private let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
    
    init() throws {
        container = try Shelf.inMemory()
    }
    
    /// A second shelf on the same container reads what the first one saved.
    private func shelf() -> Shelf {
        Shelf(container: container, covers: SavedCovers(directory: folder) { _ in throw MusicServiceError.offline })
    }
    
    private func day(_ number: Double) -> Date { Date(timeIntervalSinceReferenceDate: number * 86400) }
    
    @Test func keepsEverythingAboutAnAlbum() throws {
        let album = Album(id: "1", title: "Kind of Blue", artistName: "Miles Davis", year: "1959",
                          artwork: .image(releaseID: "r", imageID: 7), genres: ["jazz"], source: .iTunes,
                          webURL: URL(string: "https://music.apple.com/a"))
        let track = Track(id: "t", title: "So What", artistName: "Miles Davis", duration: .milliseconds(545_426),
                          webURL: URL(string: "https://music.apple.com/t"), previewURL: URL(string: "https://example.org/p"))
        let first = shelf()
        first.add(album, tracks: [track], on: day(1))
        first.rate(try #require(first.items.first), 4)
        first.write("  Late at night.\n", about: try #require(first.items.first))
        
        let item = try #require(shelf().items.first)
        #expect(item.album == album && item.addedAt == day(1))
        #expect(item.rating == 4 && item.note == "Late at night.")
        // Apple does not allow keeping previews.
        #expect(item.tracks.first?.previewURL == nil)
        #expect(item.tracks.first?.title == "So What" && item.tracks.first?.duration == track.duration)
    }
    
    @Test func removesAnAlbumForGood() throws {
        let first = shelf()
        first.add(.sample("a"), tracks: [])
        first.add(.sample("b"), tracks: [])
        first.remove(try #require(first.item(for: .sample("a"))))
        #expect(first.items.map(\.album.id) == ["b"])
        #expect(shelf().items.map(\.album.id) == ["b"])
    }
    
    @Test func knowsTheSameAlbumFromTheOtherSource() {
        let shelf = shelf()
        shelf.add(Album(id: "mb", title: "Abbey Road", artistName: "The Beatles"), tracks: [])
        let other = Album(id: "1", title: "Abbey Road (Remastered)", artistName: "The Beatles", source: .iTunes)
        #expect(shelf.item(for: other)?.album.id == "mb")
        shelf.add(other, tracks: [])
        #expect(shelf.items.count == 1)
    }
    
    @Test(arguments: [
        ("Greatest Hits", "Queen Latifah"), ("Greatest Hits II", "Queen")
    ])
    func keepsSimilarAlbumsApart(title: String, artist: String) {
        let shelf = shelf()
        shelf.add(Album(id: "1", title: "Greatest Hits", artistName: "Queen"), tracks: [])
        #expect(shelf.item(for: Album(id: "2", title: title, artistName: artist)) == nil)
    }
    
    @Test func keepsAlbumsNamedOnlyWithSignsApart() {
        let shelf = shelf()
        shelf.add(Album(id: "1", title: "÷", artistName: "Ed Sheeran"), tracks: [])
        #expect(shelf.item(for: Album(id: "2", title: "=", artistName: "Ed Sheeran")) == nil)
        #expect(shelf.item(for: Album(id: "1", title: "÷", artistName: "Ed Sheeran")) != nil)
    }
    
    @Test func takesARatingBackAndRefusesImpossibleOnes() throws {
        let shelf = shelf()
        shelf.add(.sample("a"), tracks: [])
        let item = try #require(shelf.items.first)
        shelf.rate(item, 5)
        shelf.rate(item, 6)
        shelf.rate(item, 0)
        #expect(shelf.items.first?.rating == 5)
        shelf.rate(item, nil)
        #expect(shelf.items.first?.rating == nil)
    }
    
    @Test func addsWhatArrivesLaterWithoutTouchingTheOpinion() throws {
        let shelf = shelf()
        shelf.add(.sample("a"), tracks: [])
        shelf.rate(try #require(shelf.items.first), 3)
        var album = Album.sample("a", genres: ["rock"])
        album.artwork = .albumFront(albumID: "a")
        shelf.complete(album, tracks: [Track(id: "1", title: "One", artistName: "")])
        var item = try #require(shelf.items.first)
        #expect(item.album.artwork == .albumFront(albumID: "a") && item.album.genres == ["rock"])
        #expect(item.tracks.map(\.title) == ["One"] && item.rating == 3)
        // What is known stays.
        album.artwork = .albumFront(albumID: "b")
        shelf.complete(album, tracks: [])
        item = try #require(shelf.items.first)
        #expect(item.album.artwork == .albumFront(albumID: "a") && item.tracks.count == 1)
    }
    
    /// Written by the first version with a shelf. It must stay readable, or users lose their albums.
    @Test func readsAlbumsSavedByTheFirstVersion() throws {
        let album = #"""
            {"id":"1","title":"A","artistName":"B","genres":["rock"],"source":"musicBrainz",
             "artwork":{"image":{"releaseID":"r","imageID":7}}}
            """#
        let tracks = #"[{"id":"t","title":"One","artistName":"B","duration":[3,0]}]"#
        let record = try ShelfRecord(ShelfItem(album: .sample("1"), tracks: [], addedAt: day(1)))
        record.album = Data(album.utf8)
        record.tracks = Data(tracks.utf8)
        let item = try record.item()
        #expect(item.album.artwork == .image(releaseID: "r", imageID: 7) && item.album.genres == ["rock"])
        #expect(item.tracks.first?.duration != nil)
    }
    
    @Test func sortsAndFilters() {
        func item(_ id: String, _ artist: String, _ rating: Int?, _ added: Double) -> ShelfItem {
            ShelfItem(album: Album(id: id, title: id, artistName: artist), tracks: [], rating: rating, addedAt: day(added))
        }
        let items = [item("1", "beck", 3, 1), item("2", "Air", nil, 2), item("3", "Beck", 5, 3), item("4", "Zero 7", 3, 4)]
        func order(_ order: ShelfOrder) -> String { order.sort(items).map(\.album.id).joined() }
        #expect(order(.newest) == "4321")
        #expect(order(.rating) == "3412")
        #expect(order(.artist) == "2314")
        #expect(items.filter(ShelfFilter.unrated.includes).map(\.album.id) == ["2"])
        #expect(items.filter(ShelfFilter.rated.includes).count == 3)
    }
}
