//
//  Shelf.swift
//  MusicLast
//

import Foundation
import OSLog
import SwiftData

/// The albums the user keeps. They stay on the device.
@MainActor
@Observable
final class Shelf {
    /// Newest first.
    private(set) var items: [ShelfItem] = []
    /// The last change could not be saved, and was undone.
    var hasSaveError = false
    /// The file could not be opened, so nothing is kept after the app closes.
    let isTemporary: Bool
    
    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private let covers: SavedCovers
    
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "MusicLast", category: "Shelf")
    
    init(container: ModelContainer, covers: SavedCovers, isTemporary: Bool = false) {
        context = ModelContext(container)
        context.autosaveEnabled = false
        self.covers = covers
        self.isTemporary = isTemporary
        load()
        keepCovers()
    }
    
    static func onDisk() -> Shelf {
        do {
            return Shelf(container: try ModelContainer(for: ShelfRecord.self), covers: .shared)
        } catch {
            logger.error("Could not open the shelf: \(error)")
            do {
                return Shelf(container: try inMemory(), covers: .shared, isTemporary: true)
            } catch {
                fatalError("SwiftData does not work at all: \(error)")
            }
        }
    }
    
    static func inMemory() throws -> ModelContainer {
        try ModelContainer(for: ShelfRecord.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }
    
    /// Also finds the album when it was saved from the other source, which has another ID for it.
    func item(for album: Album) -> ShelfItem? {
        if let item = items.first(where: { $0.id == album.shelfID }) { return item }
        let title = AlbumMatching.key(album.title), artist = AlbumMatching.key(album.artistName)
        guard !title.isEmpty, !artist.isEmpty else { return nil }
        return items.first { AlbumMatching.key($0.album.title) == title && AlbumMatching.key($0.album.artistName) == artist }
    }
    
    func add(_ album: Album, tracks: [Track], on date: Date = .now) {
        guard item(for: album) == nil else { return }
        let item = ShelfItem(album: album, tracks: Self.withoutPreviews(tracks), addedAt: date)
        change { context.insert(try ShelfRecord(item)) }
    }
    
    func remove(_ item: ShelfItem) {
        change {
            if let record = try record(item.id) { context.delete(record) }
        }
    }
    
    /// - Parameter rating: nil to take the rating back.
    func rate(_ item: ShelfItem, _ rating: Int?) {
        guard rating.map(ShelfItem.ratings.contains) ?? true else { return }
        update(item.id) { $0.rating = rating }
    }
    
    func write(_ note: String, about item: ShelfItem) {
        update(item.id) { $0.note = note.trimmingCharacters(in: .whitespacesAndNewlines) }
    }
    
    /// Adds what was not known yet when the album was saved.
    func complete(_ album: Album, tracks: [Track]) {
        guard let item = item(for: album) else { return }
        update(item.id) {
            $0.album.artwork = $0.album.artwork ?? album.artwork
            $0.album.webURL = $0.album.webURL ?? album.webURL
            $0.album.year = $0.album.year ?? album.year
            if $0.album.genres.isEmpty { $0.album.genres = album.genres }
            if $0.tracks.isEmpty { $0.tracks = Self.withoutPreviews(tracks) }
        }
    }
    
    // MARK: Storage
    
    private func update(_ id: String, _ edit: (inout ShelfItem) -> Void) {
        guard let old = items.first(where: { $0.id == id }) else { return }
        var new = old
        edit(&new)
        guard new != old else { return }
        change { try record(id)?.update(from: new) }
    }
    
    private func change(_ edit: () throws -> Void) {
        do {
            try edit()
            try context.save()
        } catch {
            Self.logger.error("Could not save the shelf: \(error)")
            context.rollback()
            hasSaveError = true
        }
        load()
        keepCovers()
    }
    
    private func load() {
        do {
            let records = try context.fetch(FetchDescriptor<ShelfRecord>(sortBy: [SortDescriptor(\.addedAt, order: .reverse)]))
            items = records.compactMap { record in
                do {
                    return try record.item()
                } catch {
                    // It stays on disk, where a later version may be able to read it.
                    Self.logger.error("Could not read \(record.id): \(error)")
                    return nil
                }
            }
        } catch {
            Self.logger.error("Could not read the shelf: \(error)")
        }
    }
    
    private func record(_ id: String) throws -> ShelfRecord? {
        try context.fetch(FetchDescriptor<ShelfRecord>(predicate: #Predicate { $0.id == id })).first
    }
    
    private func keepCovers() {
        covers.keep(Set(items.compactMap(\.album.artwork)))
    }
    
    /// Apple does not allow keeping previews. They are looked up again when the album is opened.
    private static func withoutPreviews(_ tracks: [Track]) -> [Track] {
        tracks.map { track in
            var track = track
            track.previewURL = nil
            return track
        }
    }
}
