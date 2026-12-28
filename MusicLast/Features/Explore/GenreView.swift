//
//  GenreView.swift
//  MusicLast
//

import SwiftUI

/// Popular albums of one genre.
struct GenreView: View {
    let genre: String
    let hue: Double
    let albums: [Album]
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(genre.genreTitle)
                    .font(.screenTitle)
                    .accessibilityAddTraits(.isHeader)
                AlbumGrid(albums: albums, origin: "genre")
            }
            .padding(Layout.margin)
        }
        .coverTheme(CoverTheme(hue: hue, saturation: 0.6))
    }
}

/// Genres as coloured cards, to browse without typing.
struct GenreCards: View {
    let model: ExploreViewModel
    
    @ScaledMetric(relativeTo: .title3) private var minimumWidth: CGFloat = 160
    
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: minimumWidth), spacing: 12)], spacing: 12) {
            ForEach(model.genres, id: \.self) { genre in
                NavigationLink(value: Route.genre(genre)) {
                    GenreCard(genre: genre, hue: model.hue(of: genre))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct GenreCard: View {
    let genre: String
    let hue: Double
    
    var body: some View {
        Text(genre.genreTitle)
            .font(.coverTitle)
            .foregroundStyle(.white)
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
            .background(alignment: .bottomTrailing) {
                VinylDisc(hue: hue, size: 92)
                    .offset(x: 26, y: 30)
            }
            .background(LinearGradient(colors: [Color(hue: hue, saturation: 0.65, brightness: 0.6),
                                                Color(hue: hue, saturation: 0.75, brightness: 0.34)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            // Clipping hides the rest of the record but leaves it tappable.
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
    }
}
