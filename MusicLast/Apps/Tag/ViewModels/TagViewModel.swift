//
//  TagViewModel.swift
//  MusicLast
//
//  Created by Macbook on 22/10/24.
//

import SwiftUI

/// A tag the user picked, with the albums loaded for it so far.
struct SelectedTag {
    let tag: Tag
    var albums: [Album] = []
    var state: LoadState = .idle
}

@MainActor
final class TagViewModel: ObservableObject {
    @Published private(set) var models: [Tag] = []
    @Published private(set) var state: LoadState = .idle
    @Published private(set) var tagsSelected: [SelectedTag] = []
    
    private let api = MusicLastAPI()
    private let pageSize = 5
    private var albumTasks: [String: Task<Void, Never>] = [:]
    
    func getList() {
        guard state != .loading, state != .loaded else { return }
        state = .loading
        Task {
            do {
                let response: TopTagsResponse = try await api.getTopTags()
                let selected = tagsSelected.map(\.tag.name)
                models = sorted((response.toptags?.tags ?? []).filter { !selected.contains($0.name) })
                state = models.isEmpty ? .empty : .loaded
            } catch {
                state = .failure(from: error)
            }
        }
    }
    
    // MARK: Selection
    
    func select(_ tag: Tag) {
        models.removeAll { $0.name == tag.name }
        tagsSelected.append(SelectedTag(tag: tag))
        pullAlbum(from: tag)
    }
    
    func deselect(_ tag: Tag) {
        albumTasks.removeValue(forKey: tag.name ?? "")?.cancel()
        tagsSelected.removeAll { $0.tag.name == tag.name }
        models = sorted(models + [tag])
    }
    
    // MARK: Albums
    
    /// Loads the next page of albums for a selected tag.
    func pullAlbum(from tag: Tag) {
        guard let current = tagsSelected.first(where: { $0.tag.name == tag.name }) else { return }
        let name = tag.name ?? ""
        let page = current.albums.count / pageSize + 1
        
        albumTasks[name]?.cancel()
        update(tag) { $0.state = .loading }
        albumTasks[name] = Task {
            do {
                let response: TagAlbumsResponse = try await api.getAlbums(by: name, and: pageSize, of: page)
                try Task.checkCancellation()
                withAnimation {
                    update(tag) {
                        $0.albums += response.albums?.album ?? []
                        $0.state = $0.albums.isEmpty ? .empty : .loaded
                    }
                }
            } catch {
                guard !Task.isCancelled else { return }
                update(tag) { $0.state = .failure(from: error) }
            }
        }
    }
    
    /// Looks the tag up again on every change: it may have been deselected
    /// while a request was running, so a stored index would be unsafe.
    private func update(_ tag: Tag, _ change: (inout SelectedTag) -> Void) {
        guard let index = tagsSelected.firstIndex(where: { $0.tag.name == tag.name }) else { return }
        change(&tagsSelected[index])
    }
    
    private func sorted(_ tags: [Tag]) -> [Tag] {
        tags.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }
}
