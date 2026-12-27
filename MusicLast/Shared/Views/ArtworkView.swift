//
//  ArtworkView.swift
//  MusicLast
//

import SwiftUI
import Kingfisher

/// A cover, or a drawn one while it loads or when the archive has none.
struct ArtworkView: View {
    let artwork: Artwork?
    let title: String
    let size: CGFloat
    var cornerRadius: CGFloat = 10
    
    @Environment(\.displayScale) private var displayScale
    
    var body: some View {
        KFImage(artwork?.url(pixels: size * displayScale))
            .placeholder { DrawnCover(title: title, size: size) }
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .accessibilityHidden(true)
    }
}

/// Initial letters on a colour that is always the same for the same title.
struct DrawnCover: View {
    let title: String
    let size: CGFloat
    
    var body: some View {
        ZStack {
            Rectangle()
                .fill(Color(hue: Self.hue(for: title), saturation: 0.45, brightness: 0.55).gradient)
            Text(Self.initials(of: title))
                .font(.system(size: size * 0.36, weight: .bold, design: .serif))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }
    
    nonisolated static func initials(of title: String) -> String {
        title.split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .prefix(2)
            .compactMap(\.first)
            .map { String($0).uppercased() }
            .joined()
    }
    
    /// `hashValue` changes on every launch, so add up the characters instead.
    nonisolated static func hue(for title: String) -> Double {
        let sum = title.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) % 360 }
        return Double(sum) / 360
    }
}
