//
//  Typography.swift
//  MusicLast
//

import SwiftUI

/// Serif for names of music, the system font for everything else. All sizes follow the user's text size.
extension Font {
    static let screenTitle = Font.system(.largeTitle, design: .serif, weight: .bold)
    static let sectionTitle = Font.system(.title2, design: .serif, weight: .bold)
    static let coverTitle = Font.system(.title3, design: .serif, weight: .bold)
    static let itemTitle = Font.system(.subheadline, design: .serif, weight: .semibold)
}

enum Layout {
    /// From the edge of the screen to the content.
    static let margin: CGFloat = 16
    static let coverCorner: CGFloat = 8
}

struct SectionHeader: View {
    let title: String
    
    var body: some View {
        Text(title)
            .font(.sectionTitle)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}
