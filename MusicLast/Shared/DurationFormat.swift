//
//  DurationFormat.swift
//  MusicLast
//

import Foundation

extension Duration {
    /// "9:05", or "1:02:03" from one hour.
    var trackTime: String {
        let time: Duration.TimeFormatStyle = self >= .seconds(3600)
            ? .time(pattern: .hourMinuteSecond)
            : .time(pattern: .minuteSecond)
        return formatted(time)
    }
}
