//
//  AppInfo.swift
//  MusicLast
//

import Foundation

enum AppInfo {
    static let isRunningTests = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    
    /// MusicBrainz and ListenBrainz ask every app to say what it is and how to reach its makers.
    /// The address comes from APP_CONTACT_URL in Config/App.xcconfig.
    static let userAgent = userAgent(
        name: Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String,
        version: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
        contact: Bundle.main.object(forInfoDictionaryKey: "ContactURL") as? String
    )
    
    static func userAgent(name: String?, version: String?, contact: String?) -> String {
        let product = "\(name ?? "MusicLast")/\(version ?? "1.0")"
        guard let contact, !contact.isEmpty else { return product }
        return "\(product) ( \(contact) )"
    }
}
