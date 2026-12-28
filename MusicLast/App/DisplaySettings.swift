//
//  DisplaySettings.swift
//  MusicLast
//

import SwiftUI

/// Whether albums in the search results are shown as a grid or a list.
@MainActor
@Observable
final class DisplaySettings {
    enum Style {
        case grid
        case list
        
        mutating func toggle() {
            self = self == .grid ? .list : .grid
        }
    }
    
    var style: Style = .grid
}
