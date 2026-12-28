//
//  Vinyl.swift
//  MusicLast
//

import SwiftUI

/// A record with a coloured label.
struct VinylDisc: View {
    /// Of the label. Nil to follow the colour of the screen.
    var hue: Double?
    let size: CGFloat
    /// Printed on the label.
    var text = ""
    
    var body: some View {
        ZStack {
            Circle()
                .fill(Color(white: 0.07))
            ForEach(0..<5, id: \.self) { ring in
                Circle()
                    .strokeBorder(.white.opacity(0.07), lineWidth: 1)
                    .padding(size * (0.04 + 0.05 * Double(ring)))
            }
            // Light on the grooves, which also makes the turning visible.
            Circle()
                .fill(AngularGradient(colors: [.clear, .white.opacity(0.2), .clear, .clear, .white.opacity(0.2), .clear, .clear],
                                      center: .center))
            Circle()
                .fill(hue.map { AnyShapeStyle(Color(hue: $0, saturation: 0.62, brightness: 0.8).gradient) } ?? AnyShapeStyle(.tint))
                .padding(size * 0.31)
            if text.isEmpty {
                Circle()
                    .fill(Color(white: 0.07))
                    .frame(width: size * 0.05)
            } else {
                Text(text)
                    .font(.system(size: size * 0.17, weight: .bold, design: .serif))
                    .foregroundStyle(.black.opacity(0.75))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// A cover with its record showing on the right.
struct RecordSleeve: View {
    let album: Album
    let size: CGFloat
    /// How much of the record is out, from 0 to 1.
    var pulledOut: CGFloat = 1
    
    /// How far the record comes out at most. Its label just shows.
    static func reach(size: CGFloat) -> CGFloat { size * 0.38 }
    
    var body: some View {
        ZStack(alignment: .leading) {
            VinylDisc(size: size * 0.94)
                .offset(x: size * 0.03 + pulledOut * Self.reach(size: size))
            ArtworkView(artwork: album.artwork, title: album.title, size: size)
                .shadow(color: .black.opacity(0.45), radius: 10, x: 4, y: 6)
        }
        .frame(width: size + Self.reach(size: size), height: size, alignment: .leading)
    }
}

/// A turning record, shown while something loads.
struct SpinningRecord: View {
    var size: CGFloat = 72
    
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    var body: some View {
        Group {
            if reduceMotion {
                ProgressView().controlSize(.large)
            } else {
                TimelineView(.animation) { context in
                    // One turn takes 1.8 seconds, as on a player at 33 rpm.
                    let turn = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.8) / 1.8
                    VinylDisc(hue: 0.01, size: size)
                        .rotationEffect(.degrees(turn * 360))
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Loading")
        .accessibilityAddTraits(.updatesFrequently)
    }
}
