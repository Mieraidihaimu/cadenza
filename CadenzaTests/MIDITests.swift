import CoreMIDI
import XCTest
@testable import Cadenza

@MainActor
final class MIDITests: XCTestCase {
    func testParserReadsNoteMessagesAndSkipsTheRest() {
        let time = Date()
        let words: [UInt32] = [
            0x2090_3C64, // note on, middle C
            0x20B0_407F, // sustain pedal
            0x3016_7E7F, 0x0000_0000, // system exclusive, two words
            0x2090_3C00, // note on with no velocity is a release
            0x2085_4040 // note off on channel 6
        ]
        XCTAssertEqual(MIDIParser.keyEvents(words: words, time: time), [
            MIDIKeyEvent(midi: 60, isDown: true, time: time),
            MIDIKeyEvent(midi: 60, isDown: false, time: time),
            MIDIKeyEvent(midi: 64, isDown: false, time: time)
        ])
    }

    func testARealVirtualKeyboardReachesTheApp() throws {
        let keyboard = MIDIKeyboard()
        var received: [MIDIKeyEvent] = []
        keyboard.onKey = { received.append($0) }
        keyboard.start()

        var client = MIDIClientRef()
        var source = MIDIEndpointRef()
        XCTAssertEqual(MIDIClientCreate("Cadenza tests" as CFString, nil, nil, &client), noErr)
        guard MIDISourceCreateWithProtocol(client, "Cadenza Test Keys" as CFString, ._1_0, &source) == noErr else {
            throw XCTSkip("This Mac cannot create a virtual MIDI source")
        }
        defer { MIDIClientDispose(client) }
        wait(until: { keyboard.sourceNames.contains("Cadenza Test Keys") })

        let struckAt = Date()
        var list = MIDIEventList()
        let packet = MIDIEventListInit(&list, ._1_0)
        _ = MIDIEventListAdd(&list, MemoryLayout<MIDIEventList>.size, packet, mach_absolute_time(), 2, [0x2090_4050, 0x2080_4000])
        XCTAssertEqual(MIDIReceivedEventList(source, &list), noErr)
        wait(until: { received.count == 2 })

        XCTAssertEqual(received.map(\.midi), [64, 64])
        XCTAssertEqual(received.map(\.isDown), [true, false])
        XCTAssertEqual(received[0].time.timeIntervalSince(struckAt), 0, accuracy: 0.02)

        MIDIEndpointDispose(source)
        wait(until: { !keyboard.sourceNames.contains("Cadenza Test Keys") })
    }

    private func wait(until condition: @escaping () -> Bool) {
        let deadline = Date().addingTimeInterval(5)
        while !condition(), Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.02))
        }
        XCTAssertTrue(condition())
    }
}
