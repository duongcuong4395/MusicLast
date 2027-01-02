import Foundation
import Testing
@testable import MusicLast

@MainActor
struct SavedCoversTests {
    /// With a space, like "Application Support".
    private let folder = URL.temporaryDirectory.appending(path: "Saved Covers \(UUID().uuidString)")
    private let one = Artwork.albumFront(albumID: "1"), two = Artwork.image(releaseID: "2", imageID: 3)
    
    private func covers(_ asked: Recorder = Recorder(), fails: Bool = false) -> SavedCovers {
        SavedCovers(directory: folder) { url in
            await asked.add(url.absoluteString)
            if fails { throw MusicServiceError.offline }
            return Data("cover".utf8)
        }
    }
    
    @Test func keepsCoversUntilTheyAreNoLongerWanted() async throws {
        let covers = covers()
        covers.keep([one, two])
        await covers.finish()
        let file = try #require(covers.file(for: one))
        #expect(try Data(contentsOf: file) == Data("cover".utf8))
        #expect(covers.file(for: two) != nil)
        covers.keep([two])
        #expect(covers.file(for: one) == nil && !FileManager.default.fileExists(atPath: file.path(percentEncoded: false)))
        #expect(covers.file(for: two) != nil)
        #expect(try folder.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
    }
    
    @Test func findsThemAgainAfterALaunch() async {
        let first = covers()
        first.keep([one])
        await first.finish()
        let asked = Recorder(), second = covers(asked)
        second.keep([one])
        await second.finish()
        #expect(second.file(for: one) != nil)
        #expect(await asked.values.isEmpty)
    }
    
    @Test func triesAgainAfterALaunchWhenOneFailed() async {
        let first = covers(fails: true)
        first.keep([one])
        await first.finish()
        #expect(first.file(for: one) == nil)
        let second = covers()
        second.keep([one])
        await second.finish()
        #expect(second.file(for: one) != nil)
    }
}
