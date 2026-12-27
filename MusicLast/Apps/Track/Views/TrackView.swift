//
//  TrackView.swift
//  MusicLast
//
//  Created by Macbook on 14/10/24.
//

import SwiftUI

struct TrackView: View {
    @EnvironmentObject var trackVM: TrackViewModel
    @Environment(\.openURL) var openURL
    
    var body: some View {
        LoadableContent(state: trackVM.state, hasContent: !trackVM.models.isEmpty,
                        emptyTitle: "No Tracks", retry: trackVM.retry) {
            ScrollView(showsIndicators: false) {
                LazyVStack {
                    ForEach(trackVM.models, id: \.id) { track in
                        track.getItemView {
                            EmptyView()
                        } playURL: {
                            if let url = URL(string: track.url ?? "") {
                                openURL(url)
                            }
                        }
                    }
                }
            }
        }
    }
}
