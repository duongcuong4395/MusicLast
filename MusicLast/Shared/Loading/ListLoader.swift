//
//  ListLoader.swift
//  MusicLast
//

import SwiftUI

/// Loads one list at a time. Starting a new load cancels the previous one,
/// so an old response can never replace a newer one.
@MainActor
@Observable
final class ListLoader<Item: Sendable> {
    typealias Fetch = @Sendable () async throws -> [Item]
    typealias Step = @Sendable ([Item]) async throws -> [Item]
    
    private(set) var items: [Item] = []
    private(set) var state: LoadState = .idle
    
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var key: String?
    @ObservationIgnored private var fetch: Fetch?
    @ObservationIgnored private var steps: [Step] = []
    @ObservationIgnored private var isImproving = false
    
    /// - Parameters:
    ///   - key: identifies the content. Nothing happens if it is already shown or on its way.
    ///   - delay: how long to wait before sending the request, used to debounce typing.
    ///   - steps: add to the items once they are shown. The items stay as they are when a step fails.
    func load(key: String, after delay: Duration = .zero, steps: [Step] = [], fetch: @escaping Fetch) {
        if key == self.key, [.loading, .loaded, .empty].contains(state) { return }
        self.key = key
        self.fetch = fetch
        self.steps = steps
        start(after: delay)
    }
    
    func retry() {
        start(after: .zero)
    }
    
    /// Stops work that nobody is waiting for. Content that is already there stays, and the next `load` starts again.
    func cancel() {
        guard state == .loading || isImproving else { return }
        task?.cancel()
        task = nil
        key = nil
        isImproving = false
        if state == .loading { state = .idle }
    }
    
    func reset() {
        cancel()
        key = nil
        fetch = nil
        steps = []
        items = []
        state = .idle
    }
    
    private func start(after delay: Duration) {
        guard let fetch else { return }
        task?.cancel()
        state = .loading
        isImproving = false
        task = Task { [weak self, steps] in
            do {
                if delay > .zero {
                    try await Task.sleep(for: delay)
                }
                var items = try await fetch()
                try Task.checkCancellation()
                withAnimation {
                    self?.items = items
                    self?.state = items.isEmpty ? .empty : .loaded
                }
                guard !items.isEmpty else { return }
                self?.isImproving = true
                for step in steps {
                    let better = try? await step(items)
                    try Task.checkCancellation()
                    guard let better else { continue }
                    items = better
                    self?.items = items
                }
                self?.isImproving = false
            } catch {
                guard !Task.isCancelled else { return }
                self?.items = []
                self?.state = .failure(from: error)
            }
        }
    }
}
