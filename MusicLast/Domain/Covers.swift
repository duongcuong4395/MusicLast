//
//  Covers.swift
//  MusicLast
//
//  Search results come without covers, because Apple allows its own only for promoting its store.
//  Covers from the Cover Art Archive are added afterwards, in steps, while the results are already shown.
//

import Foundation

/// The album a cover is wanted for.
struct CoverQuery: Hashable, Sendable {
    var appleAlbumID: String?
    var albumTitle: String
    var artistName: String
}

/// How to find the album in the open databases. The quicker and more exact way comes first.
enum CoverMethod: CaseIterable, Sendable {
    /// The databases link to the album in Apple's store.
    case appleLink
    /// Title and artist are the same.
    case name
}

protocol HasCover: Sendable {
    var artwork: Artwork? { get set }
    var coverQuery: CoverQuery? { get }
}

extension Album: HasCover {
    var coverQuery: CoverQuery? {
        CoverQuery(appleAlbumID: source == .iTunes ? id : nil, albumTitle: title, artistName: artistName)
    }
}

extension Track: HasCover {
    var coverQuery: CoverQuery? {
        albumTitle.map { CoverQuery(appleAlbumID: appleAlbumID, albumTitle: $0, artistName: artistName) }
    }
}

extension MusicService {
    /// Steps that fill in missing covers, to run after the items are on screen.
    func coverSteps<Item: HasCover>() -> [@Sendable ([Item]) async throws -> [Item]] {
        CoverMethod.allCases.map { method in
            { items in
                let queries = items.filter { $0.artwork == nil }.compactMap(\.coverQuery)
                guard !queries.isEmpty else { return items }
                let covers = try await covers(for: queries, by: method)
                return items.map { item in
                    guard item.artwork == nil, let query = item.coverQuery else { return item }
                    var item = item
                    item.artwork = covers[query]
                    return item
                }
            }
        }
    }
}
