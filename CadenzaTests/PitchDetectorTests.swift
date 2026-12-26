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

    func testTuningLoopKeepsAllSixStringsAtTheReferencePitch() throws {
        let sampleRate = 44100.0
        for a4 in [436.0, 440.0] {
            for string in GuitarString.allCases {
                let samples = ToneSynth.tuningLoop(midi: string.openMIDI, a4: a4, sampleRate: sampleRate)
                let acrossLoop = Array(samples.suffix(2048)) + Array(samples.prefix(2048))
                let estimate = try XCTUnwrap(PitchDetector.yin(
                    samples: acrossLoop, sampleRate: sampleRate, minHz: 70, maxHz: 400, a4: a4
                ), string.spokenName)
                XCTAssertEqual(estimate.midi, string.openMIDI, string.spokenName)
                XCTAssertEqual(estimate.frequency, Pitch.frequency(midi: string.openMIDI, a4: a4), accuracy: 0.2, string.spokenName)
            }
        }
    }

    func testHarmonyFindsCMajorChord() {
        let samples = ToneSynth.render(midis: [60, 64, 67], duration: 0.3, sampleRate: 44100, instrument: .piano)
        let harmony = PitchDetector.harmony(samples: samples, sampleRate: 44100, expected: [60, 64, 67])
        XCTAssertTrue(PitchDetector.matches(heardMIDI: harmony.midiNotes, expected: [60, 64, 67]))
        XCTAssertTrue(Set(harmony.pitchClasses).isSuperset(of: [0, 4, 7]))
    }

    func testHarmonyFindsBothHandsOctaves() {
        let expected = [48, 60, 64, 67]
        let samples = ToneSynth.render(midis: expected, duration: 0.35, sampleRate: 44100, instrument: .piano)
        let harmony = PitchDetector.harmony(samples: samples, sampleRate: 44100, expected: expected)
        XCTAssertTrue(PitchDetector.matches(heardMIDI: harmony.midiNotes, expected: expected), "heard \(harmony.midiNotes)")
    }

    func testHarmonyRejectsOneHandWhenBothOctavesAreRequired() {
        let expected = [48, 60]
        let rightOnly = ToneSynth.render(midis: [60], duration: 0.35, sampleRate: 44100, instrument: .piano)
        let leftOnly = ToneSynth.render(midis: [48], duration: 0.35, sampleRate: 44100, instrument: .piano)
        let rightHarmony = PitchDetector.harmony(samples: rightOnly, sampleRate: 44100, expected: expected)
        let leftHarmony = PitchDetector.harmony(samples: leftOnly, sampleRate: 44100, expected: expected)
        XCTAssertFalse(PitchDetector.matches(heardMIDI: rightHarmony.midiNotes, expected: expected), "right only heard \(rightHarmony.midiNotes)")
        XCTAssertFalse(PitchDetector.matches(heardMIDI: leftHarmony.midiNotes, expected: expected), "left only heard \(leftHarmony.midiNotes)")
        XCTAssertFalse(rightHarmony.midiNotes.contains(48), "right hand should not invent C3, heard \(rightHarmony.midiNotes)")
        XCTAssertFalse(leftHarmony.midiNotes.contains(60), "left hand should not invent C4, heard \(leftHarmony.midiNotes)")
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
