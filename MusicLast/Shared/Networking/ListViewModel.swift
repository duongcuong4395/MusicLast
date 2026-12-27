//
//  ListViewModel.swift
//  MusicLast
//

import SwiftUI

/// Loads one list at a time. Starting a new load cancels the previous one,
/// so an old response can never replace a newer one.
@MainActor
class ListViewModel<Item>: ObservableObject {
    typealias Fetch = () async throws -> [Item]
    
    @Published private(set) var models: [Item] = []
    @Published private(set) var state: LoadState = .idle
    
    private var task: Task<Void, Never>?
    private var key: String?
    private var fetch: Fetch?
    
    /// - Parameters:
    ///   - key: identifies the content. Loading the key already shown does nothing.
    ///   - delay: how long to wait before sending the request, used to debounce typing.
    func load(key: String, after delay: Duration = .zero, fetch: @escaping Fetch) {
        if key == self.key, state == .loaded || state == .empty { return }
        self.key = key
        self.fetch = fetch
        start(after: delay)
    }
    
    func retry() {
        guard fetch != nil else { return }
        start(after: .zero)
    }
    
    func reset() {
        task?.cancel()
        task = nil
        key = nil
        fetch = nil
        models = []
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
                    self?.models = items
                    self?.state = items.isEmpty ? .empty : .loaded
                }
            } catch {
                guard !Task.isCancelled else { return }
                self?.models = []
                self?.state = .failure(from: error)
            }
        }
    }
}

/// Loads the details of a single item.
@MainActor
class DetailViewModel<Item>: ObservableObject {
    @Published private(set) var model: Item?
    @Published private(set) var state: LoadState = .idle
    
    func load(_ fetch: () async throws -> Item?) async {
        guard state != .loaded else { return }
        state = .loading
        do {
            let item = try await fetch()
            try Task.checkCancellation()
            withAnimation {
                model = item
                state = item == nil ? .empty : .loaded
            }
        } catch {
            guard !Task.isCancelled else {
                state = .idle
                return
            }
            state = .failure(from: error)
        }
    }
}
