//
//  ITunesDTO.swift
//  MusicLast
//
//  Only the fields the app uses.
//  https://developer.apple.com/library/archive/documentation/AudioVideo/Conceptual/iTuneSearchAPI/
//

import Foundation

enum ITunesDTO {
    struct Response: Decodable {
        var results: [Item]
    }
    
    /// Artists, albums and songs share one list and one set of names.
    struct Item: Decodable {
        var wrapperType: String?
        var artistId: Int?
        var artistName: String?
        var artistLinkUrl: URL?
        var collectionId: Int?
        var collectionName: String?
        var collectionViewUrl: URL?
        var trackId: Int?
        var trackName: String?
        var trackViewUrl: URL?
        var previewUrl: URL?
        var trackTimeMillis: Int?
        var releaseDate: String?
        var primaryGenreName: String?
    }
}
