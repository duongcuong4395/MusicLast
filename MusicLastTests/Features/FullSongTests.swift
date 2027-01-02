import Foundation
import Testing
@testable import MusicLast

@MainActor
struct FullSongTests {
    @Test(arguments: [
        ("u + me = <3", "Olivia Rodrigo"), ("Chúng Ta Của Hiện Tại", "Sơn Tùng M-TP"), ("Q&A #1?", "AC/DC")
    ])
    func searchesForArtistAndTitle(title: String, artist: String) throws {
        let url = try #require(Track(id: "1", title: title, artistName: artist).youTubeURL)
        #expect(url.absoluteString.hasPrefix("https://www.youtube.com/results?search_query="))
        #expect(!url.absoluteString.contains("+"))
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        #expect(items == [URLQueryItem(name: "search_query", value: "\(artist) \(title)")])
    }
}
