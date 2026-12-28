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
                    .foregroundStyle(.tint)
                    .padding(.vertical, 6)
                    .padding(.horizontal, 12)
                    .background(.tint.opacity(0.16), in: Capsule())
            }
        }
    }
}

extension String {
    /// The databases write genres in lower case.
    var genreTitle: String { capitalized }
}
