//
//  ArtistView.swift
//  MusicLast
//
//  Created by Macbook on 14/10/24.
//

import SwiftUI

struct ArtistView: View {
    @EnvironmentObject var menuVM: MenuViewModel
    @EnvironmentObject var artistVM: ArtistViewModel
    
    var animation: Namespace.ID
    
    var body: some View {
        LoadableContent(state: artistVM.state, hasContent: !artistVM.models.isEmpty,
                        emptyTitle: "No Artists", retry: artistVM.retry) {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 10) {
                    ForEach(artistVM.models, id: \.name) { artist in
                        Button {
                            withAnimation {
                                artistVM.modelDetail = artist
                                menuVM.switchMenu(by: .ArtistDetail)
                            }
                        } label: {
                            ArtistRowView(model: artist)
                        }
                        .buttonStyle(.plain)
                        .matchedGeometryEffect(id: "Artist_\(artist.name)", in: animation)
                    }
                }
            }
        }
    }
}
