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
    
    private(set) var items: [Item] = []
    private(set) var state: LoadState = .idle
    
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var key: String?
    @ObservationIgnored private var fetch: Fetch?
    
    /// - Parameters:
    ///   - key: identifies the content. Nothing happens if it is already shown or on its way.
    ///   - delay: how long to wait before sending the request, used to debounce typing.
    func load(key: String, after delay: Duration = .zero, fetch: @escaping Fetch) {
        if key == self.key, [.loading, .loaded, .empty].contains(state) { return }
        self.key = key
        self.fetch = fetch
        start(after: delay)
    }
    
    func retry() {
        start(after: .zero)
    }
    
    /// Stops a load that nobody is waiting for. Finished content stays, and the next `load` starts again.
    func cancel() {
        guard state == .loading else { return }
        task?.cancel()
        task = nil
        key = nil
        state = .idle
    }
    
    func reset() {
        cancel()
        key = nil
        fetch = nil
        items = []
        state = .idle
    }
    
    private func start(after delay: Duration) {
        guard let fetch else { return }
        task?.cancel()
        state = .loading
        task = Task { [weak self] in
            do {
                if delay > .zero {
                    try await Task.sleep(for: delay)
                }
                let items = try await fetch()
                try Task.checkCancellation()
                withAnimation {
                    self?.items = items
                    self?.state = items.isEmpty ? .empty : .loaded
                }
            } catch {
                guard !Task.isCancelled else { return }
                self?.items = []
                self?.state = .failure(from: error)
            }
        }
    }
}
