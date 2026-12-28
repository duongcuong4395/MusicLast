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
    /// Loaded after the chart, so the albums do not have to wait for it.
    private let facts = DetailLoader<[String: AlbumFacts]>()
    @ObservationIgnored private let service: any MusicService
    
    init(service: any MusicService) {
        self.service = service
    }
    
    var state: LoadState { popular.state }
    
    var albums: [Album] {
        guard let selectedGenre else { return allAlbums }
        return allAlbums.filter { $0.genres.contains(selectedGenre) }
    }
    
    private var allAlbums: [Album] {
        guard let facts = facts.value else { return popular.items }
        return popular.items.map { album in
            guard let fact = facts[album.id] else { return album }
            var album = album
            album.year = fact.year
            album.genres = fact.genres
            return album
        }
    }
    
    /// The albums are there and their genres may still come.
    var isWaitingForGenres: Bool {
        state == .loaded && [.idle, .loading].contains(facts.state)
    }
    
    /// Genres with at least two popular albums, most common first.
    var genres: [String] {
        let counts = allAlbums.flatMap(\.genres).reduce(into: [String: Int]()) { $0[$1, default: 0] += 1 }
        return counts.filter { $0.value > 1 }
            .sorted { ($1.value, $0.key) < ($0.value, $1.key) }
            .prefix(20)
            .map(\.key)
    }
    
    func load() {
        popular.load(key: "popular") { [service] in try await service.popularAlbums() }
    }
    
    /// Without genres the chart is still useful, so a failure here shows no error. The next visit tries again.
    func loadGenres() async {
        guard state == .loaded else { return }
        await facts.load { [service, ids = popular.items.map(\.id)] in try await service.facts(albumIDs: ids) }
    }
    
    func retry() {
        popular.retry()
    }
    
    func toggle(_ genre: String) {
        selectedGenre = selectedGenre == genre ? nil : genre
    }
}
