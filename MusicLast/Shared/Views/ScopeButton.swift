//
//  ScopeButton.swift
//  MusicLast
//

import SwiftUI

/// One of several choices that decide what a list shows.
struct ScopeButton: View {
    let title: String
    let isActive: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isActive ? AnyShapeStyle(.black) : AnyShapeStyle(.primary))
                .padding(.horizontal, 16)
                .frame(minHeight: 36)
                .background(isActive ? AnyShapeStyle(.tint) : AnyShapeStyle(.white.opacity(0.12)), in: Capsule())
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }
}
