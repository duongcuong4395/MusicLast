//
//  GenreTag.swift
//  MusicLast
//

import SwiftUI
import WrappingHStack

/// Genres in the colour of the screen.
struct GenreTags: View {
    let genres: [String]
    
    var body: some View {
        WrappingHStack(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 8) {
            ForEach(genres, id: \.self) { genre in
                Text(genre.genreTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .padding(.vertical, 6)
                    .padding(.horizontal, 12)
                    .background(.tint.opacity(CoverTheme.tagOpacity), in: Capsule())
            }
        }
        // One stop for VoiceOver instead of one for each tag.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Genres: " + genres.map(\.genreTitle).joined(separator: ", "))
        .accessibilityAddTraits(.isStaticText)
    }
}

extension String {
    /// The databases write genres in lower case.
    var genreTitle: String {
        capitalized
            .split(separator: " ", omittingEmptySubsequences: false)
            .map { ["Edm", "Idm", "Ebm", "Uk", "Us"].contains($0) ? $0.uppercased() : String($0) }
            .joined(separator: " ")
    }
}
