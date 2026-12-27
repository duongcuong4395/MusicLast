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
    
    struct ArtistSearch: Decodable {
        var artists: [Artist]
    }
    
    struct RecordingSearch: Decodable {
        var recordings: [Recording]
    }
    
    struct ReleaseList: Decodable {
        var releases: [Release]
    }
    
    struct ReleaseGroup: Decodable {
        var id: String
        var title: String
        var score: Int?
        var primaryType: String?
        var firstReleaseDate: String?
        var artistCredit: [ArtistCredit]?
        
        enum CodingKeys: String, CodingKey {
            case id, title, score
            case primaryType = "primary-type"
            case firstReleaseDate = "first-release-date"
            case artistCredit = "artist-credit"
        }
    }
    
    struct Artist: Decodable {
        var id: String
        var name: String
        var score: Int?
        var disambiguation: String?
        var country: String?
        var area: Area?
        var lifeSpan: LifeSpan?
        var genres: [Genre]?
        var relations: [Relation]?
        
        enum CodingKeys: String, CodingKey {
            case id, name, score, disambiguation, country, area, genres, relations
            case lifeSpan = "life-span"
        }
    }
    
    struct Recording: Decodable {
        var id: String
        var title: String
        var score: Int?
        var length: Int?
        var artistCredit: [ArtistCredit]?
        var releases: [Release]?
        
        enum CodingKeys: String, CodingKey {
            case id, title, score, length, releases
            case artistCredit = "artist-credit"
        }
    }
    
    struct Release: Decodable {
        var id: String
        var title: String?
        var releaseGroup: ReleaseGroupReference?
        var media: [Medium]?
        
        enum CodingKeys: String, CodingKey {
            case id, title, media
            case releaseGroup = "release-group"
        }
    }
    
    struct ReleaseGroupReference: Decodable {
        var id: String
    }
    
    struct Medium: Decodable {
        var tracks: [Track]?
    }
    
    struct Track: Decodable {
        var title: String
        var length: Int?
        var recording: RecordingReference
    }
    
    struct RecordingReference: Decodable {
        var id: String
    }
    
    /// "A feat. B" is two credits, the first with the join phrase " feat. ".
    struct ArtistCredit: Decodable {
        var name: String
        var joinphrase: String?
        var artist: ArtistReference?
    }
    
    struct ArtistReference: Decodable {
        var id: String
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
