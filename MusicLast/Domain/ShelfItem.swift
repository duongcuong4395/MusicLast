//
//  ShelfItem.swift
//  MusicLast
//

import Foundation

/// An album the user keeps, with what they think of it.
struct ShelfItem: Identifiable, Hashable, Sendable {
    static let ratings = 1...5
    
    var album: Album
    /// Empty when the album was saved before its tracks were loaded.
    var tracks: [Track]
    /// Nil until the user has rated the album.
    var rating: Int?
    var note = ""
    let addedAt: Date
    
    var id: String { album.shelfID }
    /// Removing the item would lose something the user wrote or decided.
    var hasOpinion: Bool { rating != nil || !note.isEmpty }
}

extension Album {
    /// Both sources have their own IDs.
    var shelfID: String { "\(source.rawValue)/\(id)" }
}

enum ShelfFilter: CaseIterable, Sendable {
    case all
    case unrated
    case rated
    
    func includes(_ item: ShelfItem) -> Bool {
        switch self {
        case .all: true
        case .unrated: item.rating == nil
        case .rated: item.rating != nil
        }
    }
}

enum ShelfOrder: CaseIterable, Sendable {
    case newest
    case rating
    case artist
    
    /// Equal items keep the newest first.
    func sort(_ items: [ShelfItem]) -> [ShelfItem] {
        let newest = items.sorted { $0.addedAt > $1.addedAt }
        return switch self {
        case .newest: newest
        case .rating: newest.sorted { ($0.rating ?? 0) > ($1.rating ?? 0) }
        case .artist: newest.sorted {
            $0.album.artistName.compare($1.album.artistName, options: [.caseInsensitive, .diacriticInsensitive, .numeric],
                                        locale: .current) == .orderedAscending
        }
        }
    }
}
