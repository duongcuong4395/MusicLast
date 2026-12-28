//
//  ExploreViewModel.swift
//  MusicLast
//

import Foundation

/// Popular albums, also sorted by genre.
@MainActor
@Observable
final class ExploreViewModel {
    private let popular = ListLoader<Album>()
    /// Loaded after the chart, so the albums do not have to wait for it.
    private let facts = DetailLoader<[String: AlbumFacts]>()
    @ObservationIgnored private let service: any MusicService
    
    init(service: any MusicService) {
        self.service = service
    }
    
    var state: LoadState { popular.state }
    
    /// In chart order. Year and genres are added once they arrive.
    var albums: [Album] {
        guard let facts = facts.value else { return popular.items }
        return popular.items.map { album in
            guard let fact = facts[album.id] else { return album }
            var album = album
            album.year = fact.year
            album.genres = fact.genres
            return album
        }
    }
    
    func albums(in genre: String) -> [Album] {
        albums.filter { $0.genres.contains(genre) }
    }
    
    /// Genres with at least two popular albums, most common first.
    var genres: [String] {
        let counts = albums.flatMap(\.genres).reduce(into: [String: Int]()) { $0[$1, default: 0] += 1 }
        return counts.filter { $0.value > 1 }
            .sorted { ($1.value, $0.key) < ($0.value, $1.key) }
            .prefix(20)
            .map(\.key)
    }
    
    /// Neighbours in the list get colours that are far apart.
    func hue(of genre: String) -> Double {
        guard let index = genres.firstIndex(of: genre) else { return DrawnCover.hue(for: genre) }
        return (0.02 + Double(index) * 0.382).truncatingRemainder(dividingBy: 1)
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
}
