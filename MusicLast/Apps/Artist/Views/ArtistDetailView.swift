//
//  ArtistDetailView.swift
//  MusicLast
//
//  Created by Macbook on 16/10/24.
//

import SwiftUI

struct ArtistDetailView: View {
    @EnvironmentObject var artistVM: ArtistViewModel
    @EnvironmentObject var menuVM: MenuViewModel
    /// Separate from the search results, so going back shows the search unchanged.
    @StateObject private var topAlbumsVM = AlbumViewModel()
    @StateObject var artistTopTracksVM = ArtistTopTracksViewModel()
    var animation: Namespace.ID
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack {
                HStack {
                    Image(systemName: "chevron.left")
                        .font(.title3)
                        .onTapGesture {
                            withAnimation(.spring()) {
                                menuVM.switchMenu(by: .Search)
                            }
                            
                        }
                    Text("Back")
                        .font(.title3)
                        .onTapGesture {
                            withAnimation(.spring()) {
                                menuVM.switchMenu(by: .Search)
                            }
                        }
                    Spacer()
                    Image(systemName: "heart")
                        .font(.title2)
                }
                Divider()
                if let artist = artistVM.modelDetail {
                    ArtistItemView(model: artist)
                    .matchedGeometryEffect(id: "Artist_\(artist.name)", in: animation)
                }
                
                // MARK: Top Album
                ListAlbumView(models: topAlbumsVM.models, state: topAlbumsVM.state, title: "Top Albums",
                              emptyMessage: "This artist has no albums yet.", retry: topAlbumsVM.retry)
                    .frame(height: UIScreen.main.bounds.height/2.5)
                // MARK: Top Tracks
                ListTopTrackView()
                    .frame(height: UIScreen.main.bounds.height/2.5)
                Spacer()
                
            }
        }
        .onAppear{
            if let artist = artistVM.modelDetail {
                topAlbumsVM.loadTopAlbums(of: artist.name)
                artistTopTracksVM.loadTopTracks(of: artist.name)
            }
            
        }
        .environmentObject(artistTopTracksVM)
    }
}
