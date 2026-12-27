//
//  RateLimiter.swift
//  MusicLast
//

import Foundation

/// Spaces out requests. MusicBrainz and ListenBrainz both ask for at most one per second.
actor RateLimiter {
    private let interval: Duration
    private let clock = ContinuousClock()
    private var nextSlot: ContinuousClock.Instant?
    
    init(interval: Duration) {
        self.interval = interval
    }
    
    /// Returns when it is the caller's turn.
    func waitForTurn() async throws {
        try Task.checkCancellation()
        let now = clock.now
        let slot = max(now, nextSlot ?? now)
        let following = slot + interval
        nextSlot = following
        guard slot > now else { return }
        do {
            try await clock.sleep(until: slot)
        } catch {
            // Give the turn back, so a cancelled search does not delay the next one.
            if nextSlot == following { nextSlot = slot }
            throw error
        }
    }
}
