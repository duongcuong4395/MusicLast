//
//  AlbumMatching.swift
//  MusicLast
//

import Foundation

/// Compares albums from different databases, which spell the same album in different ways.
enum AlbumMatching {
    /// The title without " - EP", "(Remastered)" and the like. "Weezer (Blue Album)" keeps its brackets,
    /// because they tell it apart from another album.
    static func plainTitle(_ title: String) -> String {
        title
            .replacing(/\s+-\s+(Single|EP)$/, with: "")
            .replacing(#/
                \s* [(\[] [^)\]]*
                \b (remaster | remastered | deluxe | edition | version | mix | anniversary | expanded | bonus
                    | mono | stereo | legacy | complete | collector'?s | feat | explicit) \b
                [^)\]]* [)\]]
            /#.ignoresCase(), with: "")
            .trimmingCharacters(in: .whitespaces)
    }
    
    /// The same for titles that differ only in edition, case, accents or punctuation.
    static func key(_ title: String) -> String {
        words(plainTitle(title)).joined(separator: " ")
    }
    
    /// "Beatles" and "The Beatles", or "Miles Davis" and "Miles Davis & John Coltrane".
    static func isSameArtist(_ one: String, _ other: String) -> Bool {
        let one = Set(words(one)).subtracting(["the", "and"]), other = Set(words(other)).subtracting(["the", "and"])
        guard !one.isEmpty, !other.isEmpty else { return false }
        return one.isSubset(of: other) || other.isSubset(of: one)
    }
    
    private static func words(_ text: String) -> [String] {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .replacing(/['’]/, with: "")
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
    }
}
