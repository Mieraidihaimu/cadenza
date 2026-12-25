import Foundation
import SwiftUI

enum PianoPlayMode: String, CaseIterable, Identifiable, Codable {
    case slow
    case listen
    case guide

    var id: String { rawValue }

    var title: String {
        switch self {
        case .slow: "Slow"
        case .listen: "Normal"
        case .guide: "Guide"
        }
    }

    var detail: String {
        switch self {
        case .slow: "Wait for each chord before moving on."
        case .listen: "Keep time and listen while you play."
        case .guide: "Falling notes show which keys to press and how long to hold them."
        }
    }

    /// Guide and Normal both follow the clock. Slow waits for the player.
    var keepsTime: Bool {
        self != .slow
    }
}

enum MistakePolicy: String, CaseIterable, Identifiable, Codable {
    case continuePlaying
    case stopAndRestart

    var id: String { rawValue }

    var title: String {
        switch self {
        case .continuePlaying: "Continue"
        case .stopAndRestart: "Stop and restart from the previous chord"
        }
    }
}

@MainActor
final class AppSettings: ObservableObject {
    @AppStorage("pianoPlayMode") var pianoPlayModeRaw: String = PianoPlayMode.slow.rawValue
    @AppStorage("mistakePolicy") var mistakePolicyRaw: String = MistakePolicy.stopAndRestart.rawValue
    @AppStorage("voiceCoaching") var voiceCoaching: Bool = true
    @AppStorage("preferModelServing") var preferModelServing: Bool = true
    @AppStorage("modelServingPort") var modelServingPort: Int = 11435
    @AppStorage("tempoScale") var tempoScale: Double = 0.8
    @AppStorage("useMicrophone") var useMicrophone: Bool = true
    @AppStorage("metronome") var metronome: Bool = true
    @AppStorage("countIn") var countIn: Bool = true
    @AppStorage("useMIDI") var useMIDI: Bool = true
    @AppStorage("soundMIDIKeys") var soundMIDIKeys: Bool = false
    @AppStorage("showFingerNumbers") var showFingerNumbers: Bool = true
    @AppStorage("showSheetMusic") var showSheetMusic: Bool = true
    @AppStorage("concertA") var concertA: Double = 440

    var pianoPlayMode: PianoPlayMode {
        get { PianoPlayMode(rawValue: pianoPlayModeRaw) ?? .slow }
        set { pianoPlayModeRaw = newValue.rawValue }
    }

    var mistakePolicy: MistakePolicy {
        get { MistakePolicy(rawValue: mistakePolicyRaw) ?? .stopAndRestart }
        set { mistakePolicyRaw = newValue.rawValue }
    }
}
