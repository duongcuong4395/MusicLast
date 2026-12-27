//
//  LoadState.swift
//  MusicLast
//

import Foundation

/// What a screen should show for data that comes from the network.
enum LoadState: Equatable {
    case idle
    case loading
    case loaded
    case empty
    case failed(String)
    
    static func failure(from error: any Error) -> LoadState {
        .failed((error as? MusicServiceError ?? .invalidResponse).message)
    }
}
