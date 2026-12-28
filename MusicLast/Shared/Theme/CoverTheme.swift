//
//  CoverTheme.swift
//  MusicLast
//

import Kingfisher
import SwiftUI

/// Colours of a screen, taken from the cover it is about. Every hue is held to the same darkness and lightness,
/// so text stays readable whatever the cover looks like.
struct CoverTheme: Equatable, Sendable {
    var hue: Double
    var saturation: Double
    
    /// Behind everything, on every screen.
    static let base = Color(red: 0.055, green: 0.05, blue: 0.07)
    
    var backdrop: Color { Color(hue: hue, saturation: backdropSaturation, brightness: Self.backdropBrightness) }
    var accent: Color { Color(hue: hue, saturation: Self.accentSaturation, brightness: 1) }
    
    static let backdropBrightness = 0.34
    static let accentSaturation = 0.36
    /// Of the accent colour behind a genre tag.
    static let tagOpacity = 0.16
    var backdropSaturation: Double { min(max(saturation, 0.4), 0.75) }
    
    /// For covers that are missing or have no colour of their own. It matches the drawn cover.
    init(title: String) {
        self.init(hue: DrawnCover.hue(for: title), saturation: 0.5)
    }
    
    init(hue: Double, saturation: Double) {
        self.hue = hue
        self.saturation = saturation
    }
    
    /// The hue that covers most of the image, counting strong colours more. Nil for a black and white image.
    init?(image: CGImage) {
        let side = 24
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        let isDrawn = pixels.withUnsafeMutableBytes { buffer in
            guard let context = CGContext(data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8,
                                          bytesPerRow: side * 4, space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard isDrawn else { return nil }
        
        var bins = [(weight: Double, hue: Double, saturation: Double)](repeating: (0, 0, 0), count: 18)
        for start in stride(from: 0, to: pixels.count, by: 4) {
            let red = Double(pixels[start]) / 255, green = Double(pixels[start + 1]) / 255, blue = Double(pixels[start + 2]) / 255
            let high = max(red, green, blue), range = high - min(red, green, blue)
            // Greys and near blacks have a hue on paper only.
            guard high > 0.15, range / high > 0.2 else { continue }
            let sector = if high == red {
                (green - blue) / range + (green < blue ? 6 : 0)
            } else if high == green {
                (blue - red) / range + 2
            } else {
                (red - green) / range + 4
            }
            let hue = sector / 6, saturation = range / high, weight = saturation * high
            let bin = min(Int(hue * Double(bins.count)), bins.count - 1)
            bins[bin].weight += weight
            bins[bin].hue += hue * weight
            bins[bin].saturation += saturation * weight
        }
        guard let best = bins.max(by: { $0.weight < $1.weight }), best.weight > Double(side * side) * 0.02 else { return nil }
        self.init(hue: best.hue / best.weight, saturation: best.saturation / best.weight)
    }
    
    /// Reads the cover that is on screen anyway, so this costs no extra download.
    @MainActor
    static func load(for artwork: Artwork?, otherwise fallback: CoverTheme) async -> CoverTheme {
        guard let artwork, !MissingCovers.shared.contains(artwork), let url = artwork.url(pixels: 500),
              let image = try? await KingfisherManager.shared.retrieveImage(with: url).image.cgImage else {
            return fallback
        }
        return CoverTheme(image: image) ?? fallback
    }
}

extension ShapeStyle where Self == Color {
    /// Less important text. The system's secondary colour is too dark on the light part of a backdrop.
    static var quiet: Color { .white.opacity(0.75) }
}

extension View {
    /// Colours the screen after a cover: light falls from the top, and buttons and links take the same hue.
    func coverTheme(artwork: Artwork?, title: String) -> some View {
        modifier(CoverThemeModifier(artwork: artwork, fallback: CoverTheme(title: title)))
    }
    
    /// The same for a screen that is not about one cover.
    func coverTheme(_ theme: CoverTheme) -> some View {
        modifier(CoverThemeModifier(artwork: nil, fallback: theme))
    }
}

private struct CoverThemeModifier: ViewModifier {
    let artwork: Artwork?
    let fallback: CoverTheme
    
    @State private var theme: CoverTheme?
    
    private struct Subject: Equatable {
        let artwork: Artwork?
        let fallback: CoverTheme
    }
    
    func body(content: Content) -> some View {
        let theme = theme ?? fallback
        content
            .background {
                ZStack {
                    CoverTheme.base
                    LinearGradient(stops: [
                        .init(color: theme.backdrop, location: 0),
                        .init(color: theme.backdrop.opacity(0.5), location: 0.4),
                        .init(color: theme.backdrop.opacity(0.12), location: 1)
                    ], startPoint: .top, endPoint: .bottom)
                }
                .ignoresSafeArea()
            }
            .tint(theme.accent)
            .task(id: Subject(artwork: artwork, fallback: fallback)) {
                let loaded = await CoverTheme.load(for: artwork, otherwise: fallback)
                guard !Task.isCancelled else { return }
                withAnimation(.easeInOut(duration: 0.6)) { self.theme = loaded }
            }
    }
}
