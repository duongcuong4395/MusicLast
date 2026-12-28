import SwiftUI
import Testing
@testable import MusicLast

@MainActor
struct CoverThemeTests {
    /// Stripes of the same width, from left to right.
    private func image(_ colors: UIColor...) throws -> CGImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let size = CGSize(width: 120, height: 120), width = size.width / CGFloat(colors.count)
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            for (index, color) in colors.enumerated() {
                color.setFill()
                context.fill(CGRect(x: CGFloat(index) * width, y: 0, width: width, height: size.height))
            }
        }
        return try #require(image.cgImage)
    }
    
    @Test func takesTheColourThatStandsOut() throws {
        let blue = UIColor(hue: 0.6, saturation: 0.8, brightness: 0.8, alpha: 1)
        let theme = try #require(CoverTheme(image: try image(.black, .white, .gray, blue)))
        #expect(abs(theme.hue - 0.6) < 0.03)
        #expect(theme.saturation > 0.6)
    }
    
    @Test func takesTheColourWithTheLargerArea() throws {
        let theme = try #require(CoverTheme(image: try image(.green, .red, .red)))
        #expect(theme.hue < 0.04 || theme.hue > 0.96)
    }
    
    @Test func aBlackAndWhiteCoverHasNoColour() throws {
        #expect(CoverTheme(image: try image(.black, .white, .gray)) == nil)
    }
    
    /// 4.5 is what WCAG asks for body text.
    @Test func textIsReadableOnEveryColour() {
        for step in 0..<72 {
            for saturation in [0, 0.5, 1] {
                let theme = CoverTheme(hue: Double(step) / 72, saturation: saturation)
                let tag = theme.accent.opacity(CoverTheme.tagOpacity)
                #expect(contrast(of: .white, on: theme.backdrop) >= 4.5, "hue \(theme.hue)")
                #expect(contrast(of: theme.accent, on: theme.backdrop) >= 4.5, "hue \(theme.hue)")
                #expect(contrast(of: .quiet, on: theme.backdrop) >= 4.5, "hue \(theme.hue)")
                #expect(contrast(of: .white, on: tag, over: theme.backdrop) >= 4.5, "hue \(theme.hue)")
            }
        }
    }
    
    private func contrast(of text: Color, on background: Color, over backdrop: Color? = nil) -> Double {
        let background = backdrop.map { blend(background, over: components($0)) } ?? components(background)
        let light = luminance(blend(text, over: background)), dark = luminance(background)
        return (max(light, dark) + 0.05) / (min(light, dark) + 0.05)
    }
    
    private func components(_ color: Color) -> [Double] {
        let color = color.resolve(in: EnvironmentValues())
        return [Double(color.red), Double(color.green), Double(color.blue)]
    }
    
    /// Mixes the way the screen does, in sRGB.
    private func blend(_ color: Color, over background: [Double]) -> [Double] {
        let opacity = Double(color.resolve(in: EnvironmentValues()).opacity)
        return zip(components(color), background).map { $0 * opacity + $1 * (1 - opacity) }
    }
    
    private func luminance(_ components: [Double]) -> Double {
        let linear = components.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
    }
}
