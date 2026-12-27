//
//  DisplaySettings.swift
//  MusicLast
//

import SwiftUI

/// Whether albums and tracks are shown as a grid or a list, on every screen.
@MainActor
@Observable
final class DisplaySettings {
    enum Style {
        case grid
        case list
        
        var iconName: String {
            switch self {
            case .grid: "square.grid.3x3"
            case .list: "square.fill.text.grid.1x2"
            }
        }
        
        var columns: [GridItem] {
            switch self {
            case .grid: [GridItem(), GridItem(), GridItem()]
            case .list: [GridItem()]
            }
        }
        
        mutating func toggle() {
            self = self == .grid ? .list : .grid
        }
    }
    
    var style: Style = .grid
}
