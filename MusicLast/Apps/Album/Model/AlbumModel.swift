//
//  AlbumModel.swift
//  MusicLast
//
//  Created by Macbook on 14/10/24.
//

import Foundation

struct APIResponse: Codable {
    var results: Results
}

// MARK: - Results
struct Results: Codable {
    var opensearchQuery: OpensearchQuery
    var opensearchTotalResults, opensearchStartIndex, opensearchItemsPerPage: String?
    var albummatches: Albummatches?
    var artistmatches: Artistmatches?
    var trackmatches: Trackmatches?
    var attr: Attr?

    enum CodingKeys: String, CodingKey {
        case opensearchQuery = "opensearch:Query"
        case opensearchTotalResults = "opensearch:totalResults"
        case opensearchStartIndex = "opensearch:startIndex"
        case opensearchItemsPerPage = "opensearch:itemsPerPage"
        case albummatches
        case artistmatches
        case trackmatches
        case attr = "@attr"
    }
}

// MARK: - Albummatches
struct Albummatches: Codable {
    //var albums: [AlbumModel]
    var albums: [Album]
    
    enum CodingKeys: String, CodingKey {
        case albums = "album"
    }
}


// MARK: - Album
/*
struct AlbumModel: Codable {
    var name, artist: String
    var url: String?
    var image: [ImageModel]
    var streamable, mbid: String?
    var detail: AlbumDetailModel?
}
*/



// MARK: - Image
struct ImageModel: Codable {
    var text: String?
    var size: String // Size

    enum CodingKeys: String, CodingKey {
        case text = "#text"
        case size
    }
}

extension Array where Element == ImageModel {
    /// Preferred artwork URL. The API does not guarantee how many sizes it returns.
    var artworkURL: URL? {
        artworkURL(preferring: .large)
    }
    
    func artworkURL(preferring size: Size) -> URL? {
        let available = filter { !($0.text ?? "").isEmpty }
        let match = available.first { $0.size == size.rawValue } ?? available.last
        return URL(string: match?.text ?? "")
    }
}

enum Size: String, Codable {
    case extralarge = "extralarge"
    case large = "large"
    case medium = "medium"
    case small = "small"
    case mega = "mega"
    
}

// MARK: - Attr
struct Attr: Codable {
    var attrFor: String?
    var rank: Int?
    var page, perPage, totalPages: String?
    var artist: String?
    var position: String?
    var offset: Int?
    var numRes: Int?
    var total: Int?
    
    enum CodingKeys: String, CodingKey {
        case attrFor = "for"
        case rank = "rank"
        case page, perPage, totalPages, artist
        case position
        case offset
        case numRes = "num_res"
        case total
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        attrFor = try container.decodeIfPresent(String.self, forKey: .page)
        page = try container.decodeIfPresent(String.self, forKey: .page)
        perPage = try container.decodeIfPresent(String.self, forKey: .perPage)
        totalPages = try container.decodeIfPresent(String.self, forKey: .totalPages)
        artist = try container.decodeIfPresent(String.self, forKey: .artist)
        
        position = try container.decodeIfPresent(String.self, forKey: .position)
        offset = try container.decodeIfPresent(Int.self, forKey: .offset)
        numRes = try container.decodeIfPresent(Int.self, forKey: .numRes)
        
        if let totalString = try? container.decode(String.self, forKey: .total) {
            rank = Int(totalString)
        } else {
            rank = try container.decodeIfPresent(Int.self, forKey: .total)
        }
        
        if let rankString = try? container.decode(String.self, forKey: .rank) {
            rank = Int(rankString)
        } else {
            rank = try container.decodeIfPresent(Int.self, forKey: .rank)
        }
    }
}

// MARK: - OpensearchQuery
struct OpensearchQuery: Codable {
    var text, role, searchTerms, startPage: String?

    enum CodingKeys: String, CodingKey {
        case text = "#text"
        case role, searchTerms, startPage
    }
}



// MARK: - Album
struct Album: Codable { // , Equatable
    /*
    static func == (lhs: Album, rhs: Album) -> Bool {
        lhs.name == rhs.name
    }
    */
    
    var name: String
    var artist: Artist
    var playcount: Int?
    var streamable, mbid: String?
    var url: String?
    var image: [ImageModel]
    var title: String?
    var attr: Attr?
    var detail: AlbumDetailModel?
    enum CodingKeys: String, CodingKey {
        case artist, title, mbid, url, image
        case attr = "@attr"
        case name, playcount, detail
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        name = try container.decode(String.self, forKey: .name)
        
        // Kiểm tra xem artist là String hay đối tượng Artist
        if let artistName = try? container.decode(String.self, forKey: .artist) {
            artist = Artist(name: artistName, mbid: nil, url: nil)
        } else {
            artist = try container.decode(Artist.self, forKey: .artist)
        }
        
        playcount = try? container.decode(Int.self, forKey: .playcount)
        mbid = try? container.decode(String.self, forKey: .mbid)
        url = try? container.decode(String.self, forKey: .url)
        image = try container.decode([ImageModel].self, forKey: .image)
        title = try? container.decode(String.self, forKey: .title)
        attr = try? container.decode(Attr.self, forKey: .attr)
        detail = try? container.decode(AlbumDetailModel.self, forKey: .detail)
    }
}

extension Album {
    /// Different artists can release albums with the same name, so the name alone is not unique.
    var listID: String {
        "\(artist.name ?? "")|\(name)|\(mbid ?? "")"
    }
}

import SwiftUI
import Kingfisher

/// An album in a list. In list style, the details are requested only when the row is opened.
struct AlbumModelItemView: View {
    @EnvironmentObject var appVM: AppViewModel
    @StateObject private var detailVM = AlbumDetailViewModel()
    @State private var isExpanded = false
    
    var model: Album
    
    var body: some View {
        if appVM.dataViewStyle == .Grid3X3 {
            VStack {
                artwork(size: 50)
                Text(model.name)
                    .font(.caption.bold())
                    .lineLimit(2)
                    .frame(height: 40)
            }
            .accessibilityElement(children: .combine)
        } else {
            HStack(alignment: .top) {
                artwork(size: 100)
                VStack(alignment: .leading) {
                    ExpandableRowHeader(isExpanded: $isExpanded) {
                        VStack(alignment: .leading) {
                            Text(model.name)
                                .font(.system(size: 14, weight: .bold, design: .serif))
                            Text(model.artist.name ?? "")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    if isExpanded {
                        if let detail = detailVM.model {
                            AlbumDetailItemView(model: detail)
                        } else {
                            DetailStateView(state: detailVM.state, retry: loadDetail)
                        }
                    }
                }
            }
            .task(id: isExpanded) {
                guard isExpanded else { return }
                await detailVM.load(album: model.name, artist: model.artist.name ?? "")
            }
        }
    }
    
    private func artwork(size: CGFloat) -> some View {
        KFImage(model.image.artworkURL)
            .resizable()
            .scaledToFill()
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
    
    private func loadDetail() {
        Task { await detailVM.load(album: model.name, artist: model.artist.name ?? "") }
    }
}
