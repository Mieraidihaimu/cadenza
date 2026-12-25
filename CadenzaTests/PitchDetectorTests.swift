import XCTest
@testable import Cadenza

final class PitchDetectorTests: XCTestCase {
    func testYINDetectsA440() {
        let samples = ToneSynth.render(midis: [69], duration: 0.25, sampleRate: 44100, instrument: .piano)
        let estimate = PitchDetector.yin(samples: samples, sampleRate: 44100)
        XCTAssertNotNil(estimate)
        XCTAssertEqual(estimate?.midi, 69)
        XCTAssertEqual(estimate?.frequency ?? 0, 440, accuracy: 4)
    }

    func testYINDetectsGuitarLowE() {
        let samples = ToneSynth.render(midis: [40], duration: 0.3, sampleRate: 44100, instrument: .guitar)
        let estimate = PitchDetector.yin(samples: samples, sampleRate: 44100, minHz: 70, maxHz: 400)
        XCTAssertNotNil(estimate)
        XCTAssertEqual(estimate?.midi, 40)
    }

    func testHarmonyFindsCMajorChord() {
        let samples = ToneSynth.render(midis: [60, 64, 67], duration: 0.3, sampleRate: 44100, instrument: .piano)
        let harmony = PitchDetector.harmony(samples: samples, sampleRate: 44100, expected: [60, 64, 67])
        XCTAssertTrue(PitchDetector.matches(heardMIDI: harmony.midiNotes, expected: [60, 64, 67]))
        XCTAssertTrue(Set(harmony.pitchClasses).isSuperset(of: [0, 4, 7]))
    }

    func testWrongNoteDoesNotMatch() {
        XCTAssertFalse(PitchDetector.matches(heardMIDI: [62], expected: [60]))
        XCTAssertTrue(PitchDetector.matches(heardMIDI: [60], expected: [60]))
    }

    func testGuitarPositionsMapToStandardTuning() {
        XCTAssertEqual(GuitarPosition(string: 6, fret: 0).midi, 40)
        XCTAssertEqual(GuitarPosition(string: 1, fret: 0).midi, 64)
        XCTAssertEqual(GuitarPosition(string: 2, fret: 1).midi, 60)
    }
}
