//
//  MainView.swift
//  MusicLast
//

import SwiftUI

struct MainView: View {
    @State private var search: SearchViewModel
    @State private var explore: ExploreViewModel
    @State private var display = DisplaySettings()
    @State private var player = PreviewPlayer(audio: StreamedPreviewAudio())
    
    @Environment(\.scenePhase) private var scenePhase
    
    private let service: any MusicService
    
    init(service: any MusicService) {
        self.service = service
        _search = State(initialValue: SearchViewModel(service: service))
        _explore = State(initialValue: ExploreViewModel(service: service))
    }
    
    var body: some View {
        TabView {
            TabStack(service: service, explore: explore) {
                ExploreView(model: explore)
            }
            .tabItem { Label("Discover", systemImage: "opticaldisc") }
            TabStack(service: service, explore: explore) {
                SearchPageView(search: search, explore: explore)
            }
            .tabItem { Label("Search", systemImage: "magnifyingglass") }
        }
        .tint(Color(.accent))
        .environment(display)
        .environment(player)
        // iOS silences the app in the background, so show that it is paused.
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { player.pause() }
        }
        // Both tabs use the chart, so it does not belong to either of them.
        .onAppear(perform: explore.load)
        .task(id: explore.state) { await explore.loadGenres() }
    }
}
