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
    var cornerRadius: CGFloat = Layout.coverCorner
    /// False when something lies on top of the cover.
    var hasText = true
    
    @Environment(\.displayScale) private var displayScale
    
    var body: some View {
        KFImage(url)
            .placeholder { DrawnCover(title: title, size: size, hasText: hasText) }
            .onFailure { error in
                if let artwork { MissingCovers.shared.note(artwork, error: error) }
            }
            .cancelOnDisappear(true)
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .accessibilityHidden(true)
    }
    
    private var url: URL? {
        guard let artwork, !MissingCovers.shared.contains(artwork) else { return nil }
        return artwork.url(pixels: size * displayScale)
    }
}

/// A sleeve in a colour that is always the same for the same title. Large ones carry the title, small ones its initials.
struct DrawnCover: View {
    let title: String
    let size: CGFloat
    var hasText = true
    
    var body: some View {
        let hue = Self.hue(for: title)
        ZStack {
            LinearGradient(colors: [Color(hue: hue, saturation: 0.62, brightness: 0.62),
                                    Color(hue: (hue + 0.08).truncatingRemainder(dividingBy: 1), saturation: 0.7, brightness: 0.3)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            ForEach(0..<4, id: \.self) { ring in
                Circle()
                    .stroke(.white.opacity(0.13), lineWidth: max(1, size * 0.012))
                    .frame(width: size * (0.5 + 0.32 * Double(ring)))
                    .offset(x: size * 0.42, y: size * 0.42)
            }
            if !hasText {
                EmptyView()
            } else if size >= 100 {
                Text(title)
                    .font(.system(size: size * 0.115, weight: .bold, design: .serif))
                    .lineLimit(4)
                    .minimumScaleFactor(0.7)
                    .padding(size * 0.08)
                    .frame(width: size, height: size, alignment: .topLeading)
            } else {
                Text(Self.initials(of: title))
                    .font(.system(size: size * 0.36, weight: .bold, design: .serif))
            }
        }
        .foregroundStyle(.white)
        .frame(width: size, height: size)
        .clipped()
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
