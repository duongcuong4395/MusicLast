//
//  LoadStateView.swift
//  MusicLast
//

import SwiftUI

/// Shows progress, an empty message or an error with a retry button.
struct LoadStateView: View {
    let state: LoadState
    var emptyTitle: String = "No Results"
    var emptyMessage: String = "Try a different search."
    var retry: () -> Void
    
    var body: some View {
        switch state {
        case .idle, .loaded:
            EmptyView()
        case .loading:
            SpinningRecord()
                .frame(maxWidth: .infinity, minHeight: 160)
        case .empty:
            ContentUnavailableView(emptyTitle, systemImage: "music.note.list", description: Text(emptyMessage))
        case .failed(let message):
            ContentUnavailableView {
                Label("Couldn't Load", systemImage: "wifi.exclamationmark")
            } description: {
                Text(message)
            } actions: {
                Button("Try Again", action: retry)
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

/// Shows content once there is some, and the load state otherwise.
/// Content from the previous request is dimmed while a new one is loading.
struct LoadableContent<Content: View>: View {
    let state: LoadState
    let hasContent: Bool
    var emptyTitle: String = "No Results"
    var emptyMessage: String = "Try a different search."
    var retry: () -> Void
    @ViewBuilder var content: () -> Content
    
    var body: some View {
        if hasContent {
            content()
                .opacity(state == .loading ? 0.4 : 1)
                .allowsHitTesting(state != .loading)
                .overlay {
                    if state == .loading {
                        SpinningRecord()
                    }
                }
        } else {
            LoadStateView(state: state, emptyTitle: emptyTitle, emptyMessage: emptyMessage, retry: retry)
                .frame(maxWidth: .infinity, minHeight: 200)
        }
    }
}

/// Compact loading, empty and error states for the details inside a row.
struct DetailStateView: View {
    let state: LoadState
    var retry: () -> Void
    
    var body: some View {
        switch state {
        case .idle, .loading:
            ProgressView()
                .accessibilityLabel("Loading")
        case .loaded:
            EmptyView()
        case .empty:
            Text("No details available.")
                .font(.caption)
                .foregroundStyle(.secondary)
        case .failed(let message):
            VStack(alignment: .leading) {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("Try Again", action: retry)
                    .font(.caption.bold())
            }
        }
    }
}
