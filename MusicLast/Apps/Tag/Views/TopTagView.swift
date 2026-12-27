//
//  TopTagView.swift
//  MusicLast
//
//  Created by Macbook on 22/10/24.
//

import SwiftUI
import WrappingHStack

struct TopTagView: View {
    @EnvironmentObject var tagVM: TagViewModel
    
    @Namespace var anim
    
    var body: some View {
        VStack {
            WrappingHStack {
                ForEach(tagVM.tagsSelected, id: \.tag.name) { selected in
                    tagButton(selected.tag, isSelected: true) {
                        tagVM.deselect(selected.tag)
                    }
                }
            }
            if tagVM.tagsSelected.isEmpty {
                LoadableContent(state: tagVM.state, hasContent: !tagVM.models.isEmpty,
                                emptyTitle: "No Tags", emptyMessage: "Search for music instead.",
                                retry: tagVM.getList) {
                    ScrollView(showsIndicators: false) {
                        WrappingHStack(horizontalSpacing: 10, verticalSpacing: 10) {
                            ForEach(tagVM.models, id: \.name) { tag in
                                tagButton(tag, isSelected: false) {
                                    tagVM.select(tag)
                                }
                            }
                        }
                    }
                }
            } else {
                Divider()
                    .padding()
            }
            
            ForEach(tagVM.tagsSelected, id: \.tag.name) { selected in
                ListAlbumView(models: selected.albums, state: selected.state,
                              emptyMessage: "This tag has no albums yet.") {
                    tagVM.pullAlbum(from: selected.tag)
                }
            }
        }
    }
    
    private func tagButton(_ tag: Tag, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.default, action)
        } label: {
            tag.getItemView()
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .matchedGeometryEffect(id: "tag_\(tag.name ?? "")", in: anim)
    }
}

import AVKit

struct VideoPlayerView: View {
    let videoURL: URL
    
    var body: some View {
        VideoPlayer(player: AVPlayer(url: videoURL))
            .onAppear() {
                let player = AVPlayer(url: videoURL)
                player.play()
            }
    }
}

import WebKit

struct WebView: UIViewRepresentable {
    let url: URL?

    func makeUIView(context: Context) -> WKWebView {
        return WKWebView()
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        if let url = url {
            let request = URLRequest(url: url)
            uiView.load(request)
        }
    }
}
