//
//  FullSong.swift
//  MusicLast
//

import SafariServices
import SwiftUI

/// Shows where a whole song can be heard, on top of the app.
@MainActor
@Observable
final class FullSong {
    struct Page: Identifiable, Equatable {
        let url: URL
        var id: URL { url }
    }
    
    var page: Page?
    
    func watch(_ track: Track) {
        page = track.youTubeURL.map(Page.init)
    }
}

extension Track {
    /// A search, because no free source knows the video of every song. The best match comes first.
    var youTubeURL: URL? {
        var components = URLComponents(string: "https://www.youtube.com/results")
        components?.queryItems = [URLQueryItem(name: "search_query", value: "\(artistName) \(title)")]
        // A plus sign would be read as a space.
        let query = components?.percentEncodedQuery?.replacing("+", with: "%2B")
        components?.percentEncodedQuery = query
        return components?.url
    }
}

/// Places that have the whole song, for a menu.
struct FullSongMenuItems: View {
    @Environment(FullSong.self) private var fullSong
    
    let track: Track
    
    var body: some View {
        Section("Full song") {
            Button("Watch on YouTube", systemImage: "play.rectangle") { fullSong.watch(track) }
            if let url = track.webURL {
                Link(destination: url) { Label("Open in Apple Music", systemImage: "arrow.up.right") }
            }
        }
    }
}

/// The same as a button.
struct FullSongMenu: View {
    let track: Track
    
    var body: some View {
        Menu {
            FullSongMenuItems(track: track)
        } label: {
            Image(systemName: "ellipsis")
                .font(.subheadline.bold())
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .foregroundStyle(.tint)
        .accessibilityLabel("Full song of \(track.title)")
    }
}

extension View {
    /// The page opens inside the app, so the user comes back to where they were.
    func fullSongPage(_ fullSong: FullSong) -> some View {
        @Bindable var fullSong = fullSong
        return fullScreenCover(item: $fullSong.page) { page in
            SafariPage(url: page.url).ignoresSafeArea()
        }
    }
}

private struct SafariPage: UIViewControllerRepresentable {
    let url: URL
    
    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }
    
    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
