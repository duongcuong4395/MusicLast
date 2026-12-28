//
//  RateLimiter.swift
//  MusicLast
//

import Foundation

/// Spaces out requests, so that no service gets more than it allows.
actor RateLimiter {
    private let interval: Duration
    /// How many requests may go out at once after a quiet time.
    private let burst: Int
    private let clock = ContinuousClock()
    /// When the next request is due if they all kept to the interval.
    private var nextDue: ContinuousClock.Instant?
    
    init(interval: Duration, burst: Int = 1) {
        self.interval = interval
        self.burst = burst
    }
    
    /// Returns when it is the caller's turn.
    func waitForTurn() async throws {
        try Task.checkCancellation()
        let now = clock.now
        let due = max(now, nextDue ?? now)
        let slot = max(now, due - interval * (burst - 1))
        let following = due + interval
        nextDue = following
        guard slot > now else { return }
        do {
            try await clock.sleep(until: slot)
        } catch {
            // Give the turn back, so a cancelled search does not delay the next one.
            if nextDue == following { nextDue = due }
            throw error
        }
    }
}
