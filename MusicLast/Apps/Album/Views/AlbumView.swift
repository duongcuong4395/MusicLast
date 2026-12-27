//
//  AlbumView.swift
//  MusicLast
//
//  Created by Macbook on 14/10/24.
//

import SwiftUI

struct AlbumView: View {
    @EnvironmentObject var albumVM: AlbumViewModel
    
    var body: some View {
        ListAlbumView(models: albumVM.models, state: albumVM.state, retry: albumVM.retry)
    }
}

struct ListAlbumView: View {
    @EnvironmentObject var appVM: AppViewModel
    var models: [Album]
    var state: LoadState
    var title: String? = nil
    var emptyMessage: String = "Try a different search."
    
    var retry: () -> Void
    
    var body: some View {
        VStack {
            if let title = title {
                HStack {
                    Text(title)
                        .font(.title3)
                    Spacer()
                }
            }
            LoadableContent(state: state, hasContent: !models.isEmpty,
                            emptyTitle: "No Albums", emptyMessage: emptyMessage, retry: retry) {
                ScrollView(showsIndicators: false) {
                    LazyVGrid(columns: appVM.dataViewStyle.column, spacing: 5) {
                        ForEach(models, id: \.listID) { album in
                            AlbumModelItemView(model: album)
                        }
                    }
                }
            }
        }
    }
}
