//
//  LoadState.swift
//  MusicLast
//

import Foundation
import Alamofire

/// What a screen should show for data that comes from the network.
enum LoadState: Equatable {
    case idle
    case loading
    case loaded
    case empty
    case failed(String)
    
    static func failure(from error: Error) -> LoadState {
        .failed(message(for: error))
    }
    
    private static func message(for error: Error) -> String {
        if case APIError.requestError(let afError) = error,
           let urlError = afError.underlyingError as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
                return "You appear to be offline. Check your connection and try again."
            case .timedOut:
                return "The request took too long. Please try again."
            default:
                break
            }
        }
        return "Something went wrong while loading. Please try again."
    }
}
