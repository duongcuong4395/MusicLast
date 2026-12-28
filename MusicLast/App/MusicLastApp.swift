//
//  MusicLastApp.swift
//  MusicLast
//

import SwiftUI

@main
struct MusicLastApp: App {
    private let service = CombinedMusicService(userAgent: AppInfo.userAgent)
    
    var body: some Scene {
        WindowGroup {
            // Unit tests run inside the app. Keep it from calling the real services meanwhile.
            if !AppInfo.isRunningTests {
                MainView(service: service)
                    .environment(\.musicService, service)
            }
        }
    }
}

extension EnvironmentValues {
    /// Used by rows that load their own details.
    @Entry var musicService: (any MusicService)?
}
