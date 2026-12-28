//
//  MusicBrainzDTO.swift
//  MusicLast
//
//  Only the fields the app uses. https://musicbrainz.org/doc/MusicBrainz_API
//

import Foundation

enum MusicBrainzDTO {
    struct ReleaseGroupSearch: Decodable {
        var releaseGroups: [ReleaseGroup]
        
        enum CodingKeys: String, CodingKey {
            case releaseGroups = "release-groups"
        }
    }
    
    /// Web pages, each with the entries that link to it.
    struct LinkList: Decodable {
        var urls: [Link]
    }
    
    struct Link: Decodable {
        var resource: String
        var relations: [Target]
        
        struct Target: Decodable {
            var artist: Reference?
            var release: Reference?
        }
    }
    
    struct Reference: Decodable {
        var id: String
    }
    
    struct ReleaseList: Decodable {
        var releases: [Release]
    }
    
    struct ReleaseGroup: Decodable {
        var id: String
        var title: String
        var primaryType: String?
        var artistCredit: [ArtistCredit]?
        
        enum CodingKeys: String, CodingKey {
            case id, title
            case primaryType = "primary-type"
            case artistCredit = "artist-credit"
        }
    }
    
    struct Artist: Decodable {
        var area: Area?
        var lifeSpan: LifeSpan?
        var genres: [Genre]?
        var relations: [Relation]?
        
        enum CodingKeys: String, CodingKey {
            case area, genres, relations
            case lifeSpan = "life-span"
        }
    }
    
    struct Release: Decodable {
        var media: [Medium]?
    }
    
    struct Medium: Decodable {
        var tracks: [Track]?
    }
    
    struct Track: Decodable {
        var title: String
        var length: Int?
        var recording: Reference
    }
    
    /// "A feat. B" is two credits, the first with the join phrase " feat. ".
    struct ArtistCredit: Decodable {
        var name: String
        var joinphrase: String?
    }
    
    struct Area: Decodable {
        var name: String?
    }
    
    struct LifeSpan: Decodable {
        var begin: String?
        var end: String?
        var ended: Bool?
    }
    
    struct Genre: Decodable {
        var name: String
        var count: Int?
    }
    
    struct Relation: Decodable {
        var type: String
        var ended: Bool?
        var url: Resource?
        
        struct Resource: Decodable {
            var resource: String
        }
    }
}

extension [MusicBrainzDTO.ArtistCredit] {
    var displayName: String {
        map { $0.name + ($0.joinphrase ?? "") }.joined()
    }
}
