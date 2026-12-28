//
//  MissingCovers.swift
//  MusicLast
//

import Kingfisher

/// Remembers covers the archive does not have, so a list does not ask for them again every time it appears.
/// Kept until the app closes, because someone may add the cover later.
@MainActor
final class MissingCovers {
    static let shared = MissingCovers()
    
    private var artworks: Set<Artwork> = []
    
    func contains(_ artwork: Artwork) -> Bool {
        artworks.contains(artwork)
    }
    
    /// Only "not found" counts. After any other error the cover may still load next time.
    func note(_ artwork: Artwork, error: KingfisherError) {
        if error.isInvalidResponseStatusCode(404) {
            artworks.insert(artwork)
        }
    }
}
