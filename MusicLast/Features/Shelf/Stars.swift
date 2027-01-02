//
//  Stars.swift
//  MusicLast
//

import SwiftUI

/// A rating to look at.
struct Stars: View {
    let rating: Int
    
    var body: some View {
        HStack(spacing: 2) {
            ForEach(ShelfItem.ratings, id: \.self) { star in
                Image(systemName: star <= rating ? "star.fill" : "star")
            }
        }
        .accessibilityElement()
        .accessibilityLabel(rating.spokenRating)
    }
}

/// A rating to change. Tapping the current one takes it back.
struct RatingControl: View {
    let rating: Int?
    let rate: (Int?) -> Void
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(ShelfItem.ratings, id: \.self) { star in
                let isFilled = star <= (rating ?? 0)
                Button {
                    rate(star == rating ? nil : star)
                } label: {
                    Image(systemName: isFilled ? "star.fill" : "star")
                        .font(.title2)
                        .foregroundStyle(isFilled ? AnyShapeStyle(.tint) : AnyShapeStyle(.quiet))
                        .contentTransition(.symbolEffect(.replace))
                        .frame(maxWidth: 56, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        // Five stars have a fixed place, and say nothing that larger ones would say better.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .sensoryFeedback(.selection, trigger: rating)
        .accessibilityElement()
        .accessibilityLabel("Your rating")
        .accessibilityValue(rating?.spokenRating ?? "Not rated")
        .accessibilityAdjustableAction { direction in
            let current = rating ?? 0
            switch direction {
            case .increment: rate(min(current + 1, ShelfItem.ratings.upperBound))
            case .decrement: rate(current > 1 ? current - 1 : nil)
            @unknown default: break
            }
        }
    }
}

extension Int {
    var spokenRating: String { self == 1 ? "1 star" : "\(self) stars" }
}
