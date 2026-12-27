//
//  ListenBrainzDTO.swift
//  MusicLast
//
//  Only the fields the app uses. https://listenbrainz.readthedocs.io
//

import Foundation

enum ListenBrainzDTO {
    struct SitewideAlbums: Decodable {
        var payload: Payload
        
        struct Payload: Decodable {
            var releaseGroups: [Album]
            
            enum CodingKeys: String, CodingKey {
                case releaseGroups = "release_groups"
            }
        }
        
        struct Album: Decodable {
            var id: String?
            var name: String
            var artistName: String
            var artistIDs: [String]?
            var imageID: Int?
            var imageReleaseID: String?
            
            enum CodingKeys: String, CodingKey {
                case id = "release_group_mbid"
                case name = "release_group_name"
                case artistName = "artist_name"
                case artistIDs = "artist_mbids"
                case imageID = "caa_id"
                case imageReleaseID = "caa_release_mbid"
            }
        }
    }
    
    /// Facts about one album, from the metadata and the popularity endpoints.
    struct AlbumFacts: Decodable {
        var id: String?
        var album: ReleaseGroup?
        var artist: ArtistCredit?
        var tags: Tags?
        
        enum CodingKeys: String, CodingKey {
            case id = "release_group_mbid"
            case album = "release_group"
            case artist
            case tags = "tag"
        }
        
        struct ReleaseGroup: Decodable {
            var name: String?
            var date: String?
            var imageID: Int?
            var imageReleaseID: String?
            
            enum CodingKeys: String, CodingKey {
                case name, date
                case imageID = "caa_id"
                case imageReleaseID = "caa_release_mbid"
            }
        }
        
        struct ArtistCredit: Decodable {
            var name: String?
        }
        
        struct Tags: Decodable {
            var album: [Tag]?
            var artist: [Tag]?
            
            enum CodingKeys: String, CodingKey {
                case album = "release_group"
                case artist
            }
        }
        
        struct Tag: Decodable {
            var name: String
            var count: Int?
            /// Set only when the tag is an established genre.
            var genreID: String?
            
            enum CodingKeys: String, CodingKey {
                case name = "tag"
                case count
                case genreID = "genre_mbid"
            }
        }
    }
    
    struct TopRecording: Decodable {
        var id: String
        var name: String
        var artistName: String
        var albumName: String?
        var length: Int?
        var imageID: Int?
        var imageReleaseID: String?
        
        enum CodingKeys: String, CodingKey {
            case id = "recording_mbid"
            case name = "recording_name"
            case artistName = "artist_name"
            case albumName = "release_name"
            case length
            case imageID = "caa_id"
            case imageReleaseID = "caa_release_mbid"
        }
    }
    
    struct Popularity: Decodable {
        var id: String
        var listeners: Int?
        
        /// The ID has a different name for each kind of item.
        private struct Key: CodingKey {
            var stringValue: String
            var intValue: Int? { nil }
            init(_ value: String) { stringValue = value }
            init?(stringValue: String) { self.stringValue = stringValue }
            init?(intValue: Int) { nil }
        }
        
        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: Key.self)
            guard let idKey = container.allKeys.first(where: { $0.stringValue.hasSuffix("_mbid") }) else {
                throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "No ID"))
            }
            id = try container.decode(String.self, forKey: idKey)
            listeners = try container.decodeIfPresent(Int.self, forKey: Key("total_user_count"))
        }
    }
}
