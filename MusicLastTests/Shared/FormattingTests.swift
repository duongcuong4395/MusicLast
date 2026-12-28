import Foundation
import Testing
@testable import MusicLast

struct FormattingTests {
    @Test func userAgentNamesTheAppAndContact() {
        #expect(AppInfo.userAgent(name: "App", version: "2.1", contact: "https://example.org") == "App/2.1 ( https://example.org )")
        #expect(AppInfo.userAgent(name: "App", version: "2.1", contact: "") == "App/2.1")
        #expect(AppInfo.userAgent(name: nil, version: nil, contact: nil) == "MusicLast/1.0")
    }
    
    @Test func artworkPicksAnImageForTheSize() {
        let image = Artwork.image(releaseID: "r", imageID: 5)
        #expect(image.url(pixels: 150)?.absoluteString == "https://coverartarchive.org/release/r/5-250.jpg")
        #expect(image.url(pixels: 300)?.absoluteString == "https://coverartarchive.org/release/r/5-500.jpg")
        #expect(Artwork.releaseFront(releaseID: "r").url(pixels: 300)?.absoluteString == "https://coverartarchive.org/release/r/front-500")
        let front = Artwork.albumFront(albumID: "a")
        #expect(front.url(pixels: 900)?.absoluteString == "https://coverartarchive.org/release-group/a/front-500")
    }
    
    @Test func trackTime() {
        #expect(Duration.seconds(545).trackTime == "9:05")
        #expect(Duration.seconds(3723).trackTime == "1:02:03")
    }
    
    @Test func spokenTrackTime() {
        // The words depend on the language of the device.
        let spoken = Duration.seconds(545).spokenTrackTime
        #expect(spoken.contains("9") && spoken.contains("5"))
        #expect(!spoken.contains(":"))
    }
    
    @Test func genreTitle() {
        #expect("contemporary r&b".genreTitle == "Contemporary R&B")
        #expect("edm".genreTitle == "EDM")
        #expect("uk garage".genreTitle == "UK Garage")
        #expect("k-pop".genreTitle == "K-Pop")
    }
    
    @Test func year() {
        #expect(Optional("1959-08-17").year == "1959")
        #expect(Optional("").year == nil)
        #expect(String?.none.year == nil)
    }
    
    @Test func drawnCover() {
        #expect(DrawnCover.initials(of: "Kind of Blue") == "KO")
        #expect(DrawnCover.initials(of: "(What's) up?") == "WS")
        #expect(DrawnCover.initials(of: "!!!") == "")
        #expect(DrawnCover.hue(for: "Miles") == DrawnCover.hue(for: "Miles"))
        #expect((0..<1).contains(DrawnCover.hue(for: "大山百合香")))
    }
}
