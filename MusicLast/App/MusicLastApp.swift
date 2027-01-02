//
//  MusicLastApp.swift
//  MusicLast
//

import SwiftUI

@main
struct MusicLastApp: App {
    private let service = CombinedMusicService(userAgent: AppInfo.userAgent)
    // Unit tests run inside the app. Keep them away from the real shelf and the real services.
    private let shelf = AppInfo.isRunningTests ? nil : Shelf.onDisk()
    
    init() {
        // SwiftUI has no way to set the font of a navigation title.
        let bar = UINavigationBar.appearance()
        bar.largeTitleTextAttributes = [.font: UIFont.serif(.largeTitle)]
        bar.titleTextAttributes = [.font: UIFont.serif(.headline)]
    }
    
    var body: some Scene {
        WindowGroup {
            if let shelf {
                MainView(service: service, shelf: shelf)
            }
        }
    }
}

private extension UIFont {
    static func serif(_ style: TextStyle) -> UIFont {
        let descriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: style)
        let bold = descriptor.withDesign(.serif)?.withSymbolicTraits(.traitBold)
        return UIFont(descriptor: bold ?? descriptor, size: 0)
    }
}
