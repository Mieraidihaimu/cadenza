import AVFoundation
import Foundation

@MainActor
final class VoiceCoach: ObservableObject {
    @Published private(set) var modelServingReady = false
    @Published private(set) var status = "Checking local voice models…"
    @Published private(set) var lastSpoken = ""

    private let player: TonePlayer
    private let synthesizer = AVSpeechSynthesizer()
    private var speakTask: Task<Void, Never>?

    init(player: TonePlayer) {
        self.player = player
    }

    func refresh(port: Int) async {
        guard let url = URL(string: "http://127.0.0.1:\(port)/health") else { return }
        var request = URLRequest(url: url)
        request.timeoutInterval = 1.5
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            modelServingReady = statusCode == 200
            status = modelServingReady
                ? "ModelServing is ready for spoken coaching."
                : "ModelServing answered with HTTP \(statusCode). Using the Mac voice for now."
        } catch {
            modelServingReady = false
            status = "ModelServing is not running. Cadenza will use the Mac system voice until the daemon is started."
        }
    }

    func speak(_ text: String, enabled: Bool, preferModelServing: Bool, port: Int) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard enabled, !trimmed.isEmpty else { return }
        lastSpoken = trimmed
        speakTask?.cancel()
        synthesizer.stopSpeaking(at: .immediate)
        player.stop()

        speakTask = Task { [weak self] in
            guard let self else { return }
            if preferModelServing {
                if let wav = await self.synthesizeWithModelServing(trimmed, port: port) {
                    if Task.isCancelled { return }
                    self.player.playWAV(wav)
                    self.modelServingReady = true
                    self.status = "Speaking with ModelServing."
                    return
                }
            }
            if Task.isCancelled { return }
            self.speakWithSystemVoice(trimmed)
        }
    }

    func stop() {
        speakTask?.cancel()
        synthesizer.stopSpeaking(at: .immediate)
        player.stop()
    }

    func explainMistake(
        heard: [Int],
        expected: ScoreEvent,
        instrument: Instrument,
        enabled: Bool,
        preferModelServing: Bool,
        port: Int
    ) async -> String {
        let fallback = fallbackCorrection(heard: heard, expected: expected, instrument: instrument)
        guard preferModelServing else { return fallback }
        let prompt = """
        You are a concise \(instrument.title.lowercased()) teacher. In one or two short sentences, tell the student what was wrong and what to play next. Do not mention software.
        Heard: \(heard.isEmpty ? "unclear or silent" : Pitch.spokenNames(of: heard)).
        Expected: \(expected.spokenTarget).
        """
        if let answer = await chat(prompt, port: port) {
            return answer
        }
        return fallback
    }

    func transcribeCommand(samples: [Float], sampleRate: Double, port: Int) async -> String? {
        let wav = Self.wav16(samples: samples, sampleRate: sampleRate)
        guard let url = URL(string: "http://127.0.0.1:\(port)/v1/audio/transcriptions") else { return nil }
        let boundary = UUID().uuidString
        var body = Data()
        func field(_ name: String, _ value: String) {
            body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".utf8))
        }
        field("model", "whisper-1")
        field("language", "en")
        body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"command.wav\"\r\nContent-Type: audio/wav\r\n\r\n".utf8))
        body.append(wav)
        body.append(Data("\r\n--\(boundary)--\r\n".utf8))

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        request.timeoutInterval = 20
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            struct Output: Decodable { let text: String }
            return try JSONDecoder().decode(Output.self, from: data).text
        } catch {
            return nil
        }
    }

    private func synthesizeWithModelServing(_ text: String, port: Int) async -> Data? {
        guard let url = URL(string: "http://127.0.0.1:\(port)/v1/audio/speech") else { return nil }
        struct Input: Encodable {
            let model = "kokoro"
            let input: String
            let voice = "af_heart"
            let response_format = "wav"
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(Input(input: text))
        request.timeoutInterval = 30
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200, data.count > 44 else { return nil }
            return data
        } catch {
            return nil
        }
    }

    private func chat(_ prompt: String, port: Int) async -> String? {
        guard let url = URL(string: "http://127.0.0.1:\(port)/v1/chat/completions") else { return nil }
        struct Message: Encodable { let role: String; let content: String }
        struct Input: Encodable {
            let model = "apple-foundation"
            let messages: [Message]
            let max_tokens = 80
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(
            Input(messages: [
                Message(role: "system", content: "You teach beginner guitar and piano. Keep replies short and kind."),
                Message(role: "user", content: prompt)
            ])
        )
        request.timeoutInterval = 20
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            struct Output: Decodable {
                struct Choice: Decodable {
                    struct Msg: Decodable { let content: String }
                    let message: Msg
                }
                let choices: [Choice]
            }
            return try JSONDecoder().decode(Output.self, from: data).choices.first?.message.content
        } catch {
            return nil
        }
    }

    private func speakWithSystemVoice(_ text: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-GB") ?? AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = 0.47
        synthesizer.speak(utterance)
        status = modelServingReady ? status : "Speaking with the Mac system voice."
    }

    private func fallbackCorrection(heard: [Int], expected: ScoreEvent, instrument: Instrument) -> String {
        if heard.isEmpty {
            return "I did not hear \(expected.spokenTarget). Try that \(expected.isChord ? "chord" : "note") again."
        }
        if instrument == .guitar, let position = expected.guitar.first {
            return "That was \(Pitch.spokenNames(of: heard)). Place \(position.label) and play \(Pitch.spokenName(midi: expected.notes[0]))."
        }
        return "You played \(Pitch.spokenNames(of: heard)). The music asks for \(expected.spokenTarget)."
    }

    static func wav16(samples: [Float], sampleRate: Double) -> Data {
        let rate = UInt32(sampleRate.rounded())
        var pcm = Data(capacity: samples.count * 2)
        for sample in samples {
            let clipped = max(-1, min(1, sample))
            var value = Int16((clipped * Float(Int16.max)).rounded())
            withUnsafeBytes(of: &value) { pcm.append(contentsOf: $0) }
        }
        var data = Data()
        func append<T: FixedWidthInteger>(_ value: T) {
            var little = value.littleEndian
            withUnsafeBytes(of: &little) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: "RIFF".utf8)
        append(UInt32(36 + pcm.count))
        data.append(contentsOf: "WAVEfmt ".utf8)
        append(UInt32(16))
        append(UInt16(1))
        append(UInt16(1))
        append(rate)
        append(rate * 2)
        append(UInt16(2))
        append(UInt16(16))
        data.append(contentsOf: "data".utf8)
        append(UInt32(pcm.count))
        data.append(pcm)
        return data
    }
}
