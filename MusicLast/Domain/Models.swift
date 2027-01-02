//
//  Models.swift
//  MusicLast
//
//  What the app works with. Nothing here knows which web service the data came from.
//

import Foundation

struct Album: Identifiable, Hashable, Codable, Sendable {
    /// The ID in `source`. For MusicBrainz it is the release group.
    let id: String
    var title: String
    var artistName: String
    var year: String?
    var artwork: Artwork?
    /// Most used genre first.
    var genres: [String] = []
    var source = Catalog.musicBrainz
    /// Page in Apple's store.
    var webURL: URL?
}

/// Where an album comes from, and so who knows its tracks.
enum Catalog: String, Codable, Sendable {
    case musicBrainz
    case iTunes
}

/// What the popular albums chart leaves out.
struct AlbumFacts: Hashable, Sendable {
    var year: String?
    /// Most used genre first.
    var genres: [String]
}

struct Artist: Identifiable, Hashable, Sendable {
    /// ID in Apple's store, where artists are searched.
    let id: String
    var name: String
    /// Also tells artists with the same name apart.
    var genre: String?
    /// Page in Apple's store.
    var webURL: URL?
}

struct ArtistDetail: Hashable, Sendable {
    var genres: [String]
    var area: String?
    var activeYears: String?
    var links: [ArtistLink]
}

struct ArtistLink: Identifiable, Hashable, Sendable {
    var title: String
    var url: URL
    var id: URL { url }
}

struct Track: Identifiable, Hashable, Codable, Sendable {
    let id: String
    var title: String
    var artistName: String
    var albumTitle: String?
    var appleAlbumID: String?
    var duration: Duration?
    var artwork: Artwork?
    /// Page in Apple's store.
    var webURL: URL?
    /// A short piece of the song, from Apple's store. Apple allows playing it only next to a link to the store,
    /// and it must not be saved.
    var previewURL: URL?
}

/// An album of another source, found in Apple's store.
struct StoreEdition: Hashable, Sendable {
    var webURL: URL?
    /// The tracks that were asked about. Those the store has too got their preview and page.
    var tracks: [Track]
}

/// Where to find a cover in the Cover Art Archive.
enum Artwork: Hashable, Codable, Sendable {
    /// A known image, which is the fastest to load.
    case image(releaseID: String, imageID: Int)
    /// Whatever front cover the archive has for one edition. There may be none.
    case releaseFront(releaseID: String)
    /// The same for the album as a whole.
    case albumFront(albumID: String)
    
    /// - Parameter pixels: longest side needed. The archive also has 1200, which is slow to load and hardly looks better
    ///   at the sizes used here.
    func url(pixels: CGFloat) -> URL? {
        let size = pixels > 250 ? 500 : 250
        return switch self {
        case .image(let releaseID, let imageID):
            URL(string: "https://coverartarchive.org/release/\(releaseID)/\(imageID)-\(size).jpg")
        case .releaseFront(let releaseID):
            URL(string: "https://coverartarchive.org/release/\(releaseID)/front-\(size)")
        case .albumFront(let albumID):
            URL(string: "https://coverartarchive.org/release-group/\(albumID)/front-\(size)")
        }
    }
}
