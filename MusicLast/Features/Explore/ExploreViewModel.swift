//
//  ExploreViewModel.swift
//  MusicLast
//

import Foundation

/// Popular albums, which the user can narrow down by genre without another request.
@MainActor
@Observable
final class ExploreViewModel {
    private(set) var selectedGenre: String?
    
    private let popular = ListLoader<Album>()
    @ObservationIgnored private let service: any MusicService
    
    init(service: any MusicService) {
        self.service = service
    }
    
    var state: LoadState { popular.state }
    
    var albums: [Album] {
        guard let selectedGenre else { return popular.items }
        return popular.items.filter { $0.genres.contains(selectedGenre) }
    }
    
    /// Genres with at least two popular albums, most common first.
    var genres: [String] {
        let counts = popular.items.flatMap(\.genres).reduce(into: [String: Int]()) { $0[$1, default: 0] += 1 }
        return counts.filter { $0.value > 1 }
            .sorted { ($1.value, $0.key) < ($0.value, $1.key) }
            .prefix(20)
            .map(\.key)
    }
    
    func load() {
        popular.load(key: "popular") { [service] in try await service.popularAlbums() }
    }
    
    func retry() {
        popular.retry()
    }
    
    func toggle(_ genre: String) {
        selectedGenre = selectedGenre == genre ? nil : genre
    }
}
