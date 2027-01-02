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
    @State private var fullSong = FullSong()
    
    @Environment(\.scenePhase) private var scenePhase
    
    private let service: any MusicService
    @Bindable private var shelf: Shelf
    
    init(service: any MusicService, shelf: Shelf) {
        self.service = service
        self.shelf = shelf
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
            TabStack(service: service, explore: explore) {
                ShelfView()
            }
            .tabItem { Label("Shelf", systemImage: "square.stack.fill") }
        }
        .tint(Color(.accent))
        .environment(display)
        .environment(player)
        .environment(shelf)
        .fullSongPage(fullSong)
        .environment(fullSong)
        // Two songs at once would be noise.
        .onChange(of: fullSong.page) { player.pause() }
        .alert("Couldn't Save", isPresented: $shelf.hasSaveError) {} message: {
            Text("Your shelf could not be changed. Check that your device has free space and try again.")
        }
        // iOS silences the app in the background, so show that it is paused.
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { player.pause() }
        }
        // Both tabs use the chart, so it does not belong to either of them.
        .onAppear(perform: explore.load)
        .task(id: explore.state) { await explore.loadGenres() }
    }
}
