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
    
    /// Facts about one album, from the metadata endpoint.
    struct AlbumFacts: Decodable {
        var album: ReleaseGroup?
        var tags: Tags?
        
        enum CodingKeys: String, CodingKey {
            case album = "release_group"
            case tags = "tag"
        }
        
        struct ReleaseGroup: Decodable {
            var date: String?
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
}
