//
//  AppIcon.swift
//  MusicLast
//
//  Draws the app icon. Not part of the app. To change the icon, edit this file and run, from the project folder:
//  swift Design/AppIcon.swift MusicLast/Assets.xcassets/AppIcon.appiconset
//

import AppKit
import SwiftUI

struct Look {
    var sleeve: [Color]
    var label: [Color]
    var shine: Double
    var edge: Color
    
    static let light = Look(
        sleeve: [Color(hue: 0.03, saturation: 0.62, brightness: 1), Color(hue: 0.96, saturation: 0.75, brightness: 0.74),
                 Color(hue: 0.86, saturation: 0.7, brightness: 0.36)],
        label: [Color(hue: 0.1, saturation: 0.5, brightness: 1), Color(hue: 0.02, saturation: 0.62, brightness: 1)],
        shine: 0.34, edge: .clear
    )
    static let dark = Look(
        sleeve: [Color(hue: 0.96, saturation: 0.72, brightness: 0.42), Color(hue: 0.92, saturation: 0.65, brightness: 0.2),
                 Color(hue: 0.75, saturation: 0.3, brightness: 0.08)],
        label: [Color(hue: 0.08, saturation: 0.52, brightness: 1), Color(hue: 0.01, saturation: 0.66, brightness: 0.92)],
        shine: 0.36, edge: .white.opacity(0.16)
    )
    /// iOS colours this one itself, going by brightness.
    static let tinted = Look(
        sleeve: [Color(white: 0.42), Color(white: 0.24), Color(white: 0.1)],
        label: [Color(white: 1), Color(white: 0.8)],
        shine: 0.4, edge: .white.opacity(0.25)
    )
}

/// A record in the corner of its sleeve, like the genre cards in the app.
struct AppIcon: View {
    let look: Look
    
    var body: some View {
        ZStack {
            LinearGradient(colors: look.sleeve, startPoint: .topLeading, endPoint: .bottomTrailing)
            record
                .compositingGroup()
                .shadow(color: .black.opacity(0.45), radius: 44, x: -12, y: -8)
                .offset(x: 184, y: 184)
        }
        .frame(width: 1024, height: 1024)
        .clipped()
    }
    
    private var record: some View {
        let size: CGFloat = 980
        let light = Color.white.opacity(look.shine)
        return ZStack {
            Circle().fill(Color(white: 0.06))
            Circle().fill(AngularGradient(colors: [.clear, light, .clear, .clear, light, .clear, .clear], center: .center,
                                          angle: .degrees(20)))
            ForEach(0..<4, id: \.self) { groove in
                Circle()
                    .strokeBorder(.black.opacity(0.55), lineWidth: 9)
                    .padding(size * (0.05 + 0.062 * CGFloat(groove)))
            }
            Circle().strokeBorder(look.edge, lineWidth: 5)
            Circle()
                .fill(LinearGradient(colors: look.label, startPoint: .top, endPoint: .bottom))
                .frame(width: size * 0.42)
            Circle().fill(Color(white: 0.06)).frame(width: size * 0.075)
        }
        .frame(width: size, height: size)
    }
}

@MainActor
func save(_ look: Look, to file: URL) throws {
    let renderer = ImageRenderer(content: AppIcon(look: look))
    // The App Store refuses icons with transparency.
    renderer.isOpaque = true
    guard let image = renderer.cgImage,
          let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
        throw CocoaError(.fileWriteUnknown)
    }
    try png.write(to: file)
}

try MainActor.assumeIsolated {
    guard CommandLine.arguments.count == 2 else { fatalError("Give the folder to write to.") }
    let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
    try save(.light, to: folder.appending(path: "AppIcon.png"))
    try save(.dark, to: folder.appending(path: "AppIcon-Dark.png"))
    try save(.tinted, to: folder.appending(path: "AppIcon-Tinted.png"))
}
