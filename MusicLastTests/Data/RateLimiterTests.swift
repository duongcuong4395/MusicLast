import Foundation
import Testing
@testable import MusicLast

struct RateLimiterTests {
    @Test func spacesOutRequests() async throws {
        let limiter = RateLimiter(interval: .milliseconds(100))
        let elapsed = try await ContinuousClock().measure {
            try await withThrowingTaskGroup(of: Void.self) { group in
                for _ in 0..<4 { group.addTask { try await limiter.waitForTurn() } }
                try await group.waitForAll()
            }
        }
        #expect(elapsed >= .milliseconds(300))
    }
    
    @Test func aCancelledCallerGivesItsTurnBack() async throws {
        let limiter = RateLimiter(interval: .seconds(2))
        try await limiter.waitForTurn()
        let start = ContinuousClock.now
        let cancelled = Task { try await limiter.waitForTurn() }
        try await Task.sleep(for: .milliseconds(100))
        cancelled.cancel()
        await #expect(throws: CancellationError.self) { try await cancelled.value }
        try await limiter.waitForTurn()
        // Two seconds after the first turn, not four.
        #expect(start.duration(to: .now) < .seconds(3))
    }
}
