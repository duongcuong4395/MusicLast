//
//  ShelfRecord.swift
//  MusicLast
//

import Foundation
import SwiftData

/// A `ShelfItem` on disk.
@Model
final class ShelfRecord {
    @Attribute(.unique) var id: String
    /// The album and its tracks as JSON. They are only ever read as a whole.
    /// Properties added to `Album` or `Track` later must be optional, or saved albums can no longer be read.
    var album: Data
    var tracks: Data
    var rating: Int?
    var note: String
    var addedAt: Date
    
    init(_ item: ShelfItem) throws {
        id = item.id
        album = try Self.encode(item.album)
        tracks = try Self.encode(item.tracks)
        rating = item.rating
        note = item.note
        addedAt = item.addedAt
    }
    
    func update(from item: ShelfItem) throws {
        album = try Self.encode(item.album)
        tracks = try Self.encode(item.tracks)
        rating = item.rating
        note = item.note
    }
    
    func item() throws -> ShelfItem {
        let decoder = JSONDecoder()
        return ShelfItem(album: try decoder.decode(Album.self, from: album), tracks: try decoder.decode([Track].self, from: tracks),
                         rating: rating, note: note, addedAt: addedAt)
    }
    
    private static func encode(_ value: some Encodable) throws -> Data {
        try JSONEncoder().encode(value)
    }
}
