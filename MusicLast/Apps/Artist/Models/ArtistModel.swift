//
//  ArtistModel.swift
//  MusicLast
//
//  Created by Macbook on 14/10/24.
//

import Foundation
import SwiftUI
import Kingfisher

// MARK: - Artistmatches
struct Artistmatches: Codable {
    var artists: [ArtistModel]
    
    enum CodingKeys: String, CodingKey {
        case artists = "artist"
    }
}

// MARK: - Artist
struct ArtistModel: Codable {
    var name: String
    var listeners, mbid: String?
    var url: String?
    var streamable: String?
    var images: [ImageModel]
    
    var detail: ArtistDetailModel?
    
    enum CodingKeys: String, CodingKey {
        case images = "image"
        case name, listeners, mbid, url, streamable
        case detail
    }
}

/// An artist in the search results. Uses only data from the search response.
struct ArtistRowView: View {
    var model: ArtistModel
    
    var body: some View {
        HStack(spacing: 12) {
            ArtistAvatarView(model: model, size: 44)
            VStack(alignment: .leading) {
                Text(model.name)
                    .font(.system(size: 14, weight: .bold, design: .serif))
                if let listeners = formatString(value: model.listeners ?? "") {
                    Text("\(listeners) listeners")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

/// Header of the artist screen: loads and shows the artist's details.
struct ArtistItemView: View {
    @StateObject private var detailVM = ArtistDetailViewModel()
    @Environment(\.openURL) var openURL
    var model: ArtistModel
    
    var body: some View {
        VStack(alignment: .leading) {
            HStack(spacing: 12) {
                ArtistAvatarView(model: model, size: 44)
                    .onTapGesture {
                        if let url = URL(string: model.url ?? "") {
                            openURL(url)
                        }
                    }
                Text(model.name)
                    .font(.system(size: 18, weight: .bold, design: .serif))
                Spacer()
            }
            Group {
                if let detail = detailVM.model {
                    ArtistDetailItemView(model: detail) {
                        EmptyView().toAnyView()
                    }
                } else {
                    DetailStateView(state: detailVM.state) {
                        Task { await detailVM.load(artist: model.name) }
                    }
                    .frame(maxWidth: .infinity, minHeight: 60)
                }
            }
            .padding(10)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
        }
        .task {
            await detailVM.load(artist: model.name)
        }
    }
}

struct ArtistAvatarView: View {
    var model: ArtistModel
    var size: CGFloat
    
    var body: some View {
        KFImage(model.images.artworkURL)
            .placeholder { progress in
                Circle()
                    .fadeInEffect(duration: 100, isLoop: true)
            }
            .resizable()
            .scaledToFill()
            .clipShape(Circle())
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
