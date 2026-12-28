import Foundation
import Kingfisher
import Testing
@testable import MusicLast

@MainActor
struct MissingCoversTests {
    private func failure(status: Int) -> KingfisherError {
        let response = HTTPURLResponse(url: URL(string: "https://example.org")!, statusCode: status, httpVersion: nil, headerFields: nil)!
        return .responseError(reason: .invalidHTTPStatusCode(response: response))
    }
    
    @Test func remembersOnlyCoversThatDoNotExist() {
        let covers = MissingCovers()
        let missing = Artwork.albumFront(albumID: "1"), unlucky = Artwork.albumFront(albumID: "2")
        covers.note(missing, error: failure(status: 404))
        covers.note(unlucky, error: failure(status: 503))
        #expect(covers.contains(missing))
        #expect(!covers.contains(unlucky))
    }
}
