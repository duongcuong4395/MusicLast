//
//  TopTrackView.swift
//  MusicLast
//
//  Created by Macbook on 16/10/24.
//

import SwiftUI
import Kingfisher

struct ListTopTrackView: View {
    @EnvironmentObject var artistTopTracksVM: ArtistTopTracksViewModel
    @EnvironmentObject var appVM: AppViewModel
    
    var body: some View {
        VStack {
            HStack {
                Text("Top Tracks")
                    .font(.title3)
                Spacer()
            }
            LoadableContent(state: artistTopTracksVM.state, hasContent: !artistTopTracksVM.models.isEmpty,
                            emptyTitle: "No Tracks", emptyMessage: "This artist has no tracks yet.",
                            retry: artistTopTracksVM.retry) {
                ScrollView(showsIndicators: false) {
                    LazyVGrid(columns: appVM.dataViewStyle.column, spacing: 5) {
                        ForEach(artistTopTracksVM.models, id: \.name) { track in
                            TopTrackItemView(model: track)
                        }
                    }
                }
            }
        }
    }
}

/// A track in a list. In list style, the details are requested only when the row is opened.
struct TopTrackItemView: View {
    @EnvironmentObject var appVM: AppViewModel
    @StateObject private var detailVM = TrackDetailViewModel()
    @State private var isExpanded = false
    @Namespace private var animation
    var model: ArtistTrackModel
    
    var body: some View {
        VStack(alignment: .leading) {
            if appVM.dataViewStyle != .Stack {
                artwork(size: 100, shape: RoundedRectangle(cornerRadius: 10))
                Text(model.name ?? "")
                    .font(.caption.bold())
                    .lineLimit(2)
                    .frame(height: 40)
            } else {
                HStack(alignment: .top) {
                    artwork(size: 30, shape: Circle())
                    VStack(alignment: .leading) {
                        ExpandableRowHeader(isExpanded: $isExpanded) {
                            Text(model.name ?? "")
                                .font(.system(size: 14, weight: .bold, design: .serif))
                        }
                        if isExpanded {
                            if let detail = detailVM.model {
                                TrackDetailItemView(track: detail) {
                                    EmptyView().toAnyView()
                                }
                            } else {
                                DetailStateView(state: detailVM.state) {
                                    Task { await loadDetail() }
                                }
                            }
                        }
                    }
                }
                .task(id: isExpanded) {
                    guard isExpanded else { return }
                    await loadDetail()
                }
            }
        }
    }
    
    private func artwork(size: CGFloat, shape: some Shape) -> some View {
        KFImage(model.image?.artworkURL)
            .resizable()
            .scaledToFill()
            .clipShape(shape)
            .frame(width: size, height: size)
            .matchedGeometryEffect(id: "topTrack_image_\(model.name ?? "")", in: animation)
            .accessibilityHidden(true)
    }
    
    private func loadDetail() async {
        await detailVM.load(track: model.name ?? "", artist: model.artist?.name ?? "")
    }
}
