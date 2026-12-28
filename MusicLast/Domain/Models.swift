//
//  Models.swift
//  MusicLast
//
//  What the app works with. Nothing here knows which web service the data came from.
//

import Foundation

struct Album: Identifiable, Hashable, Sendable {
    /// MusicBrainz release group ID.
    let id: String
    var title: String
    var artistName: String
    var artistID: String?
    var year: String?
    var artwork: Artwork?
    /// Most used genre first.
    var genres: [String] = []
}

/// What the popular albums chart leaves out.
struct AlbumFacts: Hashable, Sendable {
    var year: String?
    /// Most used genre first.
    var genres: [String]
}

struct Artist: Identifiable, Hashable, Sendable {
    let id: String
    var name: String
    /// Tells artists with the same name apart, for example "jazz trumpeter".
    var summary: String?
    var country: String?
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

struct Track: Identifiable, Hashable, Sendable {
    let id: String
    var title: String
    var artistName: String
    var albumTitle: String?
    var duration: Duration?
    var artwork: Artwork?
    
    var webURL: URL? {
        URL(string: "https://musicbrainz.org/recording/\(id)")
    }
}

/// Where to find a cover in the Cover Art Archive.
enum Artwork: Hashable, Sendable {
    /// A known image, which is the fastest to load.
    case image(releaseID: String, imageID: Int)
    /// Whatever cover the archive has for the album. There may be none.
    case albumFront(albumID: String)
    
    /// - Parameter pixels: longest side needed. The archive has 250, 500 and 1200.
    func url(pixels: CGFloat) -> URL? {
        let size = [250, 500].first { CGFloat($0) >= pixels } ?? 1200
        return switch self {
        case .image(let releaseID, let imageID):
            URL(string: "https://coverartarchive.org/release/\(releaseID)/\(imageID)-\(size).jpg")
        case .albumFront(let albumID):
            URL(string: "https://coverartarchive.org/release-group/\(albumID)/front-\(size)")
        }
    }
}
