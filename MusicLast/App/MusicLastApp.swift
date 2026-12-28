//
//  MusicLastApp.swift
//  MusicLast
//

import SwiftUI

@main
struct MusicLastApp: App {
    private let service = CombinedMusicService(userAgent: AppInfo.userAgent)
    
    init() {
        // SwiftUI has no way to set the font of a navigation title.
        let bar = UINavigationBar.appearance()
        bar.largeTitleTextAttributes = [.font: UIFont.serif(.largeTitle)]
        bar.titleTextAttributes = [.font: UIFont.serif(.headline)]
    }
    
    var body: some Scene {
        WindowGroup {
            // Unit tests run inside the app. Keep it from calling the real services meanwhile.
            if !AppInfo.isRunningTests {
                MainView(service: service)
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
