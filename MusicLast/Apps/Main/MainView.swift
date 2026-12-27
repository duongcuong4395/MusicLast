//
//  MainView.swift
//  MusicLast
//
//  Created by Macbook on 14/10/24.
//

import SwiftUI

struct MainView: View {
    @EnvironmentObject var appVM: AppViewModel
    
    @StateObject var menuVM = MenuViewModel()
    
    @StateObject var pageVM = PageViewModel()
    @StateObject var albumVM = AlbumViewModel()
    @StateObject var artistVM = ArtistViewModel()
    @StateObject var trackVM = TrackViewModel()
    
    @StateObject var tagVM = TagViewModel()
    
    
    @Namespace private var animation
    
    var body: some View {
        VStack {
            HStack {
                Text("Last.fm")
                    .font(.system(size: 35, weight: .bold, design: .serif))
                    .foregroundStyle(.red)
                    .onTapGesture {
                        guard menuVM.menu != .Search else { return }
                        withAnimation {
                            menuVM.menu = .Search
                        }
                    }
                Spacer()
                Image(systemName: "heart")
                    .font(.title2)
                appVM.dataViewStyle.itemView
                    .onTapGesture {
                        withAnimation(.spring()) {
                            appVM.dataViewStyle = appVM.dataViewStyle == .Grid3X3 ? .Stack : .Grid3X3
                        }
                    }
            }
            
            Text("Get your own music profile at Last.fm, the world’s largest social music platform.")
                .font(.caption)
            menuVM.menu.getView(with: animation)
        }
        .padding()
        .environmentObject(pageVM)
        .environmentObject(menuVM)
        .environmentObject(albumVM)
        .environmentObject(artistVM)
        .environmentObject(trackVM)
        .environmentObject(tagVM)
        .onAppear{
            tagVM.getList()
        }
    }
}

struct SearchPageView: View {
    @EnvironmentObject var appVM: AppViewModel
    @EnvironmentObject var pageVM: PageViewModel
    @EnvironmentObject var albumVM: AlbumViewModel
    @EnvironmentObject var artistVM: ArtistViewModel
    @EnvironmentObject var trackVM: TrackViewModel
    var animation: Namespace.ID
    
    /// How long the user has to stop typing before a search is sent.
    private let typingDelay: Duration = .milliseconds(350)
    
    private var query: String {
        appVM.textSearch.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    var body: some View {
        VStack {
            TextFieldSearchView()
            Divider()
            if query.isEmpty {
                TopTagView()
            } else {
                HStack {
                    ForEach(Page.allCases, id: \.self) { page in
                        Button {
                            withAnimation {
                                pageVM.page = page
                            }
                        } label: {
                            page.getItemView(isActive: pageVM.page == page)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(pageVM.page == page ? .isSelected : [])
                    }
                }
                pageVM.page.getView(with: animation)
            }
        }
        .onChange(of: query) {
            if query.isEmpty {
                albumVM.reset()
                artistVM.reset()
                trackVM.reset()
            } else {
                search(after: typingDelay)
            }
        }
        .onChange(of: pageVM.page) {
            search()
        }
    }
    
    /// Searches only the visible tab. The others load when the user opens them.
    private func search(after delay: Duration = .zero) {
        guard !query.isEmpty else { return }
        switch pageVM.page {
        case .Album:
            albumVM.search(by: query, after: delay)
        case .Artist:
            artistVM.search(by: query, after: delay)
        case .Track:
            trackVM.search(by: query, after: delay)
        }
    }
}

struct TextFieldSearchView: View {
    @EnvironmentObject var appVM: AppViewModel
    
    var body: some View {
        HStack{
            Image(systemName: "magnifyingglass")
                .padding(.leading, 5)
                .accessibilityHidden(true)
            // Names of artists and albums are rarely dictionary words, so autocorrect would change them.
            TextField("Enter album, track, artist", text: $appVM.textSearch)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
            
            if !appVM.textSearch.isEmpty {
                Button {
                    appVM.textSearch = ""
                } label: {
                    Image(systemName: "xmark.circle")
                }
                .padding(.trailing, 5)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.vertical, 3)
        .background(
            .ultraThinMaterial,
            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
        )
    }
}


extension View {
    func toAnyView() -> AnyView {
        AnyView(self)
    }
}
