import Foundation
import Testing
@testable import MusicLast

/// Measures search against the real services. Off by default, because it needs a network and takes a minute or two.
///
///     TEST_RUNNER_LIVE_TESTS=1 xcodebuild test ... -only-testing:MusicLastTests/LiveSearchTests
@Suite(.enabled(if: ProcessInfo.processInfo.environment["LIVE_TESTS"] == "1"))
struct LiveSearchTests {
    @Test func atLeast95PercentOfSearchesSucceed() async throws {
        let service = CombinedMusicService(userAgent: AppInfo.userAgent)
        let words = ["abbey road", "radiohead", "creep", "thriller", "björk", "imagine", "ok computer",
                     "nina simone", "take five", "sơn tùng", "adele", "hurt", "blue train", "hallelujah"]
        var seconds: [Double] = []
        var failures: [String] = []
        for (index, word) in words.enumerated() {
            let start = ContinuousClock.now
            do {
                let count = switch index % 3 {
                case 0: try await service.searchAlbums(word).count
                case 1: try await service.searchArtists(word).count
                default: try await service.searchTracks(word).count
                }
                if count == 0 { failures.append("\(word): no results") }
            } catch {
                failures.append("\(word): \(error)")
            }
            seconds.append(start.duration(to: .now) / .seconds(1))
            // Stay below Apple's limit, so that waiting for a turn is not measured.
            try await Task.sleep(for: .seconds(3))
        }
        let times = seconds.map { String(format: "%.1f", $0) }.joined(separator: " ")
        print("LIVE searches=\(words.count) failures=\(failures) seconds=\(times)")
        #expect(Double(words.count - failures.count) / Double(words.count) >= 0.95)
    }
    
    /// Prints how many of the first 20 albums get a cover, and when. There is no target, because it depends on
    /// how busy MusicBrainz is.
    @Test func coversFound() async throws {
        let service = CombinedMusicService(userAgent: AppInfo.userAgent)
        for word in ["abbey road", "thriller", "ok computer", "blue train", "miles davis"] {
            var albums = Array(try await service.searchAlbums(word).prefix(20))
            let start = ContinuousClock.now
            var progress: [String] = []
            for step: @Sendable ([Album]) async throws -> [Album] in service.coverSteps() {
                let result = try? await step(albums)
                albums = result ?? albums
                let time = String(format: "%.1f s", start.duration(to: .now) / .seconds(1))
                progress.append("\(albums.filter { $0.artwork != nil }.count)\(result == nil ? " (failed)" : "") after \(time)")
            }
            print("LIVE covers \(word): albums=\(albums.count) \(progress)")
        }
    }
}
