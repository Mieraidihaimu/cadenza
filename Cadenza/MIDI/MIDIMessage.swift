import Foundation

/// A key going down or up.
struct MIDIKeyEvent: Equatable, Sendable {
    var midi: Int
    var isDown: Bool
    var time: Date
}

enum MIDIParser {
    /// Reads note messages from MIDI 1.0 Universal MIDI Packet words. Everything else is skipped.
    static func keyEvents(words: [UInt32], time: Date) -> [MIDIKeyEvent] {
        var events: [MIDIKeyEvent] = []
        var index = 0
        while index < words.count {
            let word = words[index]
            let messageType = Int(word >> 28)
            index += wordCount(messageType: messageType)
            guard messageType == 2 else { continue }
            let status = (word >> 20) & 0xF
            let note = Int((word >> 8) & 0x7F)
            let velocity = word & 0x7F
            switch status {
            case 0x9: events.append(MIDIKeyEvent(midi: note, isDown: velocity > 0, time: time))
            case 0x8: events.append(MIDIKeyEvent(midi: note, isDown: false, time: time))
            default: break
            }
        }
        return events
    }

    private static func wordCount(messageType: Int) -> Int {
        switch messageType {
        case 0x0, 0x1, 0x2, 0x6, 0x7: 1
        case 0x3, 0x4, 0x8, 0x9, 0xA: 2
        case 0xB, 0xC: 3
        default: 4
        }
    }
}
