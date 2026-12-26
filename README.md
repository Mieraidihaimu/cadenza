# Cadenza

A native Mac app for step-by-step guitar and piano. Tune a guitar, work through beginner lessons, and practise classical pieces while Cadenza listens.

## What it does

- **Guitar tuner.** Standard E A D G B E, with cents, sharp/flat guidance, a sustained MIDI-pitched reference tone, and a short guitar preview. Match the tone by ear, then stop it to check the meter.
- **Step-by-step lessons.** Guitar starts with holding the instrument, naming strings, and tuning. Piano starts with middle C, a five-finger pattern, first chords, and both hands together.
- **Note reading.** A separate section teaches the staff, treble clef, bass clef, middle C, rhythm, sharps and flats, and key signatures. Practice shows a note on the staff: name it, or play the matching piano key.
- **Full piano keyboard.** Practice and lessons show all 88 keys, from A0 to C8.
- **Classical pieces.** Public-domain teaching arrangements, including Romance, Greensleeves, Lágrima, Bach's Bourrée, Ode to Joy, Minuet in G, Für Elise, Prelude in C, Canon in D, and Gymnopédie No. 1. The piano pieces use both hands and longer note sequences.
- **Slow mode.** Cadenza waits for each note or chord before moving on.
- **Normal / listen mode.** The music keeps time. Cadenza listens and flags a wrong note or chord.
- **Guide mode.** For every piano piece, falling notes show which keys to press. The bar length is how long to hold the note. Blue bars are the left hand, gold bars are the right hand.
- **MIDI keyboard.** Plug one in and Cadenza connects to it. Notes, chords, and hold lengths come from the keys, not the microphone.
- **Metronome and count-in.** Timed modes click the beat, count you in for one bar, and report each note as early, on time, or late.
- **Hands separately.** Practise the left or right hand while Cadenza plays the other.
- **Finger numbers.** Shown on piano keys, guitar frets, and falling notes.
- **Sheet music.** The staff scrolls while you play, with rhythm, key signatures, and accidentals. Where a piece is stored with simplified rhythm, the practice screen says so.
- **Saved progress.** Finished lessons, best tempo, and trouble spots are kept on this Mac in `~/Library/Application Support/Cadenza/progress.json`. Home suggests a short practice for the day.
- **Mistake handling.** Continue, or stop and restart from the previous chord. This is a setting, and the practice screen also offers both actions after a mistake.
- **Voice coaching.** Spoken instructions and corrections. Cadenza talks to a local [ModelServing](https://github.com/Mieraidihaimu/ModelServing) daemon for Kokoro speech, Whisper commands, and short teaching replies. If the daemon is off, it uses the Mac system voice.

You can play a MIDI keyboard, play a real instrument into the microphone, or click the on-screen piano and fretboard.

**Known limitation:** the microphone often misses correct piano notes and chords. Use a MIDI keyboard for piano when you can.

## Requirements

- Apple Silicon Mac
- macOS 15 or later
- Xcode 16 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) only if you change `project.yml`

Optional, for the richer voice:

```sh
cd ~/Documents/Projects/ModelServing
make build
make start
curl -s http://127.0.0.1:11435/health
```

## Build and run

```sh
make run
```

Or:

```sh
xcodegen generate
xcodebuild -project Cadenza.xcodeproj -scheme Cadenza -destination 'platform=macOS' -derivedDataPath build build
open build/Build/Products/Debug/Cadenza.app
```

Allow microphone access when macOS asks. Cadenza needs it to tune a guitar and to check notes while you play.

## Tests

```sh
make test
```

The tests cover pitch detection, chord matching, slow-mode following, listen-mode mistakes, restarting from the previous chord, Guide-mode falling notes with hold lengths, staff positions for note reading, MIDI input, note timing, separate hands, finger numbers, sheet music, and saved progress. The MIDI test creates a virtual MIDI source.

## Voice commands

In a practice session, choose **Voice command** and say one of:

- continue
- restart
- slower
- guide
- stop

## Project layout

- `Cadenza/Audio` — microphone capture, YIN pitch detection, chord matching, and tone playback
- `Cadenza/Practice` — tuner and follow/listen practice engine, timing, and theory quizzes
- `Cadenza/MIDI` — CoreMIDI keyboard input
- `Cadenza/Progress` — saved progress and the daily practice plan
- `Cadenza/Voice` — ModelServing client with a system-voice fallback
- `Cadenza/Content` — lessons and classical teaching arrangements
- `Cadenza/Views` — SwiftUI Mac interface
