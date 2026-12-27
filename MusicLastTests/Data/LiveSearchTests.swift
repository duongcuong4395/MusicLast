import Foundation
import Testing
@testable import MusicLast

/// Measures search against the real services. Off by default, because it needs a network and takes a minute or two.
///
///     TEST_RUNNER_LIVE_TESTS=1 xcodebuild test ... -only-testing:MusicLastTests/LiveSearchTests
@Suite(.enabled(if: ProcessInfo.processInfo.environment["LIVE_TESTS"] == "1"))
struct LiveSearchTests {
    @Test func atLeast95PercentOfSearchesSucceed() async throws {
        let service = OpenMusicService(userAgent: AppInfo.userAgent)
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
        }
        let times = seconds.map { String(format: "%.1f", $0) }.joined(separator: " ")
        print("LIVE searches=\(words.count) failures=\(failures) seconds=\(times)")
        #expect(Double(words.count - failures.count) / Double(words.count) >= 0.95)
    }
}
