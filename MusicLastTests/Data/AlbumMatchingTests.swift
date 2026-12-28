import Testing
@testable import MusicLast

struct AlbumMatchingTests {
    @Test(arguments: [
        ("Abbey Road (Remastered)", "Abbey Road"),
        ("Abbey Road (2019 Mix)", "abbey road"),
        ("Thriller (25th Anniversary) [Deluxe Edition]", "Thriller"),
        ("Creep - EP", "Creep"),
        ("Sgt. Pepper’s Lonely Hearts Club Band", "Sgt. Pepper's Lonely Hearts Club Band"),
        ("Début", "Debut"),
        ("Emotion (feat. Somebody)", "Emotion")
    ]) func sameAlbum(one: String, other: String) {
        #expect(AlbumMatching.key(one) == AlbumMatching.key(other))
    }
    
    @Test(arguments: [
        ("Weezer (Blue Album)", "Weezer (Green Album)"),
        ("Thriller 40", "Thriller"),
        ("Greatest Hits", "Greatest Hits II"),
        ("Thriller (Steve Aoki Midnight Hour Remix) - Single", "Thriller")
    ]) func differentAlbums(one: String, other: String) {
        #expect(AlbumMatching.key(one) != AlbumMatching.key(other))
    }
    
    @Test func artists() {
        #expect(AlbumMatching.isSameArtist("The Beatles", "Beatles"))
        #expect(AlbumMatching.isSameArtist("Miles Davis", "Miles Davis & John Coltrane"))
        #expect(AlbumMatching.isSameArtist("Björk", "Bjork"))
        #expect(!AlbumMatching.isSameArtist("Air", "Fairport Convention"))
        #expect(!AlbumMatching.isSameArtist("The The", "The Beatles"))
        #expect(!AlbumMatching.isSameArtist("", "Beatles"))
    }
}
