//
//  SavedCovers.swift
//  MusicLast
//

import Foundation
import Kingfisher

/// Covers of the albums on the shelf, as files, so that the shelf looks the same without a connection.
/// The image cache is not enough for that: it drops covers that were not shown for a week.
@MainActor
final class SavedCovers {
    typealias Download = @Sendable (URL) async throws -> Data
    
    static let shared = SavedCovers(directory: .applicationSupportDirectory.appending(path: "Covers"), download: downloadJPEG)
    
    private let directory: URL
    private let download: Download
    private var files: Set<String>
    private var wanted: Set<Artwork> = []
    private var task: Task<Void, Never>?
    
    init(directory: URL, download: @escaping Download) {
        self.directory = directory
        self.download = download
        files = Set((try? FileManager.default.contentsOfDirectory(atPath: directory.path(percentEncoded: false))) ?? [])
    }
    
    func file(for artwork: Artwork) -> URL? {
        files.contains(artwork.fileName) ? directory.appending(path: artwork.fileName) : nil
    }
    
    /// Downloads what is missing and deletes everything else. A cover that fails is tried again next time.
    func keep(_ artworks: Set<Artwork>) {
        guard artworks != wanted || task == nil else { return }
        wanted = artworks
        let names = Set(artworks.map(\.fileName))
        for name in files.subtracting(names) {
            try? FileManager.default.removeItem(at: directory.appending(path: name))
            files.remove(name)
        }
        task?.cancel()
        task = Task { await downloadMissing() }
    }
    
    /// For tests.
    func finish() async {
        await task?.value
    }
    
    private func downloadMissing() async {
        for artwork in wanted where !files.contains(artwork.fileName) {
            guard let url = artwork.url(pixels: 500), let data = try? await download(url) else { continue }
            guard !Task.isCancelled else { return }
            do {
                try prepareDirectory()
                try data.write(to: directory.appending(path: artwork.fileName), options: .atomic)
                files.insert(artwork.fileName)
            } catch {
                return
            }
        }
    }
    
    private func prepareDirectory() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        // They can be downloaded again, so they do not belong in the user's backup.
        var values = URLResourceValues(), directory = directory
        values.isExcludedFromBackup = true
        try directory.setResourceValues(values)
    }
    
    /// Takes the cover from the image cache if it is there.
    private static let downloadJPEG: Download = { url in
        let image = try await KingfisherManager.shared.retrieveImage(with: url).image
        guard let data = image.jpegData(compressionQuality: 0.9) else { throw MusicServiceError.invalidResponse }
        return data
    }
}

private extension Artwork {
    var fileName: String {
        switch self {
        case .image(let releaseID, let imageID): "image-\(releaseID)-\(imageID).jpg"
        case .releaseFront(let releaseID): "release-\(releaseID).jpg"
        case .albumFront(let albumID): "album-\(albumID).jpg"
        }
    }
}

extension Artwork {
    /// Where to load the cover from. Nil when the archive is known not to have it.
    @MainActor
    func source(pixels: CGFloat) -> Source? {
        guard let url = url(pixels: pixels) else { return nil }
        if let file = SavedCovers.shared.file(for: self) {
            // The same key as the download, so a cover that is on screen does not load again once it is saved.
            return .provider(LocalFileImageDataProvider(fileURL: file, cacheKey: url.absoluteString))
        }
        return MissingCovers.shared.contains(self) ? nil : .network(url)
    }
}
