//
//  ShelfView.swift
//  MusicLast
//

import SwiftUI

/// The albums the user keeps.
struct ShelfView: View {
    @Environment(Shelf.self) private var shelf
    @Environment(\.dynamicTypeSize) private var typeSize
    
    @State private var filter = ShelfFilter.all
    @State private var order = ShelfOrder.newest
    
    var body: some View {
        let items = order.sort(shelf.items.filter(filter.includes))
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if shelf.isTemporary {
                    Label("Your shelf could not be opened. Changes are lost when the app closes.", systemImage: "exclamationmark.triangle")
                        .font(.subheadline)
                }
                if shelf.items.isEmpty {
                    EmptyShelf()
                } else {
                    summary
                    filters
                    if items.isEmpty {
                        ContentUnavailableView(filter.emptyTitle, systemImage: "opticaldisc", description: Text(filter.emptyMessage))
                            .frame(maxWidth: .infinity, minHeight: 240)
                    } else {
                        grid(items)
                    }
                }
            }
            .padding(.horizontal, Layout.margin)
            .padding(.vertical, 8)
        }
        .navigationTitle("Shelf")
        .toolbar {
            if shelf.items.count > 1 { orderMenu }
        }
        .coverTheme(artwork: items.first?.album.artwork, title: items.first?.album.title ?? "Shelf")
    }
    
    private var summary: some View {
        let rated = shelf.items.count { $0.rating != nil }
        return Text("^[\(shelf.items.count) album](inflect: true) · \(rated) rated")
            .font(.headline)
            .foregroundStyle(.tint)
    }
    
    private var filters: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(ShelfFilter.allCases, id: \.self) { item in
                    ScopeButton(title: item.title, isActive: filter == item) {
                        withAnimation(.snappy) { filter = item }
                    }
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
    }
    
    private var orderMenu: some View {
        Menu {
            Picker("Sort by", selection: $order.animation(.snappy)) {
                ForEach(ShelfOrder.allCases, id: \.self) { Text($0.title) }
            }
        } label: {
            Label("Sort", systemImage: "arrow.up.arrow.down")
        }
    }
    
    private func grid(_ items: [ShelfItem]) -> some View {
        LazyVGrid(columns: AlbumGrid.columns(typeSize), spacing: 24) {
            ForEach(items) { item in
                AlbumLink(album: item.album, origin: "shelf", detail: item.spokenOpinion) {
                    VStack(alignment: .leading, spacing: 6) {
                        AlbumCard(album: item.album)
                        opinion(of: item)
                    }
                }
            }
        }
    }
    
    @ViewBuilder
    private func opinion(of item: ShelfItem) -> some View {
        if item.hasOpinion {
            HStack(spacing: 8) {
                if let rating = item.rating { Stars(rating: rating) }
                if !item.note.isEmpty { Image(systemName: "text.quote") }
            }
            .font(.caption2)
            .foregroundStyle(.tint)
        }
    }
}

private struct EmptyShelf: View {
    var body: some View {
        VStack(spacing: 20) {
            VinylDisc(size: 150)
            VStack(spacing: 8) {
                Text("Nothing here yet")
                    .font(.sectionTitle)
                Text("Open an album and tap “Add to shelf”. You can rate it and write down what you think.")
                    .font(.subheadline)
                    .foregroundStyle(.quiet)
            }
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: 340)
        .frame(maxWidth: .infinity, minHeight: 380)
    }
}

private extension ShelfItem {
    var spokenOpinion: String? {
        let parts = [rating.map(\.spokenRating), note.isEmpty ? nil : "Has a note"].compactMap(\.self)
        return parts.isEmpty ? nil : parts.joined(separator: ", ")
    }
}

private extension ShelfFilter {
    var title: String {
        switch self {
        case .all: "All"
        case .unrated: "To listen"
        case .rated: "Rated"
        }
    }
    
    var emptyTitle: String {
        self == .rated ? "No Ratings Yet" : "All Rated"
    }
    
    var emptyMessage: String {
        self == .rated ? "Open an album on your shelf and tap a star." : "You have rated every album on your shelf."
    }
}

private extension ShelfOrder {
    var title: String {
        switch self {
        case .newest: "Recently added"
        case .rating: "Highest rated"
        case .artist: "Artist"
        }
    }
}
