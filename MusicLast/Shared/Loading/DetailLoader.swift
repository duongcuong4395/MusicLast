//
//  DetailLoader.swift
//  MusicLast
//

import SwiftUI

/// Loads the details of one item, once.
@MainActor
@Observable
final class DetailLoader<Value: Sendable> {
    private(set) var value: Value?
    private(set) var state: LoadState = .idle
    
    func load(_ fetch: @Sendable () async throws -> Value) async {
        guard state != .loaded else { return }
        state = .loading
        do {
            let value = try await fetch()
            try Task.checkCancellation()
            withAnimation {
                self.value = value
                state = .loaded
            }
        } catch {
            state = Task.isCancelled ? .idle : .failure(from: error)
        }
    }
}
