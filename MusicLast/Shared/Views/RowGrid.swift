//
//  RowGrid.swift
//  MusicLast
//

import SwiftUI

/// Rows in one column on iPhone, and side by side where the screen is wide enough.
struct RowGrid<Content: View>: View {
    @ViewBuilder var content: () -> Content
    
    /// Grows with the text, so large text gets fewer columns.
    @ScaledMetric(relativeTo: .subheadline) private var minimumWidth: CGFloat = 340
    
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: minimumWidth), spacing: 32)], spacing: 14, content: content)
    }
}
