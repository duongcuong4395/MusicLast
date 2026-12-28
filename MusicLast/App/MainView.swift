//
//  MainView.swift
//  MusicLast
//

import SwiftUI

struct MainView: View {
    @State private var search: SearchViewModel
    @State private var explore: ExploreViewModel
    @State private var display = DisplaySettings()
    @State private var selectedArtist: Artist?
    
    @Namespace private var animation
    
    private let service: any MusicService
    
    init(service: any MusicService) {
        self.service = service
        _search = State(initialValue: SearchViewModel(service: service))
        _explore = State(initialValue: ExploreViewModel(service: service))
    }
    
    var body: some View {
        VStack {
            header
            if let selectedArtist {
                ArtistDetailView(artist: selectedArtist, service: service, animation: animation) {
                    withAnimation(.spring()) { self.selectedArtist = nil }
                }
            } else {
                SearchPageView(search: search, explore: explore, animation: animation) { artist in
                    withAnimation { selectedArtist = artist }
                }
            }
        }
        .padding()
        .environment(display)
    }
    
    private var header: some View {
        VStack {
            HStack {
                Text("MusicLast")
                    .font(.system(size: 35, weight: .bold, design: .serif))
                    .foregroundStyle(.red)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button {
                    withAnimation(.spring()) { display.style.toggle() }
                } label: {
                    Image(systemName: display.style.iconName)
                        .font(.title2)
                        .padding()
                }
                .buttonStyle(.plain)
                .accessibilityLabel(display.style == .grid ? "Show as list" : "Show as grid")
            }
            Text("Search by the iTunes Store. Music data from MusicBrainz and ListenBrainz. Covers from the Cover Art Archive.")
                .font(.caption)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
