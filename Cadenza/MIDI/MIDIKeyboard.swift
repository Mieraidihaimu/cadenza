import AVFoundation
import CoreMIDI
import Foundation

/// Listens to every connected MIDI source and follows keyboards as they are plugged in and out.
@MainActor
final class MIDIKeyboard: ObservableObject {
    @Published private(set) var sourceNames: [String] = []
    @Published private(set) var lastError: String?

    var onKey: ((MIDIKeyEvent) -> Void)?

    private var client = MIDIClientRef()
    private var port = MIDIPortRef()
    private var connected: Set<MIDIEndpointRef> = []

    var isConnected: Bool { !sourceNames.isEmpty }

    func start() {
        guard client == 0 else { return }
        // CoreMIDI calls these blocks on its own threads. The main queue keeps messages in order.
        let clientStatus = MIDIClientCreateWithBlock("Cadenza" as CFString, &client) { @Sendable [weak self] notification in
            guard notification.pointee.messageID == .msgSetupChanged else { return }
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self?.connectSources() }
            }
        }
        guard clientStatus == noErr else {
            lastError = "MIDI is not available (error \(clientStatus))."
            return
        }
        let portStatus = MIDIInputPortCreateWithProtocol(client, "Cadenza input" as CFString, ._1_0, &port) { @Sendable [weak self] list, _ in
            let events = Self.keyEvents(in: list)
            guard !events.isEmpty else { return }
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let self else { return }
                    for event in events { self.onKey?(event) }
                }
            }
        }
        guard portStatus == noErr else {
            lastError = "Cadenza could not open a MIDI input (error \(portStatus))."
            return
        }
        connectSources()
    }

    private func connectSources() {
        let sources = (0..<MIDIGetNumberOfSources()).map(MIDIGetSource)
        for source in connected.subtracting(sources) {
            MIDIPortDisconnectSource(port, source)
        }
        connected.formIntersection(sources)
        for source in sources where !connected.contains(source) {
            if MIDIPortConnectSource(port, source, nil) == noErr {
                connected.insert(source)
            }
        }
        let names = sources.filter(connected.contains).map(Self.name)
        if names != sourceNames { sourceNames = names }
    }

    private static func name(of source: MIDIEndpointRef) -> String {
        var name: Unmanaged<CFString>?
        guard MIDIObjectGetStringProperty(source, kMIDIPropertyDisplayName, &name) == noErr, let name else {
            return "MIDI keyboard"
        }
        return name.takeRetainedValue() as String
    }

    private nonisolated static func keyEvents(in list: UnsafePointer<MIDIEventList>) -> [MIDIKeyEvent] {
        let now = Date()
        let hostNow = mach_absolute_time()
        var events: [MIDIKeyEvent] = []
        for packet in list.unsafeSequence() {
            let stamp = packet.pointee.timeStamp
            // A zero stamp means "now". Nothing was played in the future.
            let age = stamp == 0 || stamp >= hostNow ? 0 : AVAudioTime.seconds(forHostTime: hostNow - stamp)
            events += MIDIParser.keyEvents(words: Array(packet.words()), time: now.addingTimeInterval(-age))
        }
        return events
    }
}
