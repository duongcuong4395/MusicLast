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
                let backdrop = luminance(theme.backdrop)
                #expect((luminance(theme.accent) + 0.05) / (backdrop + 0.05) >= 4.5, "hue \(theme.hue)")
                #expect(1.05 / (backdrop + 0.05) >= 4.5, "hue \(theme.hue)")
            }
        }
    }
    
    private func luminance(_ color: Color) -> Double {
        let color = color.resolve(in: EnvironmentValues())
        return 0.2126 * Double(color.linearRed) + 0.7152 * Double(color.linearGreen) + 0.0722 * Double(color.linearBlue)
    }
}
