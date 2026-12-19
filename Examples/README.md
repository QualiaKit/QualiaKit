# QualiaKit sample apps

Open a project in Xcode 16.4 or newer and select the scheme with the same name.
Each app uses the Swift package at the root of this checkout. Keep the directory
structure intact. Run on a simulator to see results, or choose a signing team
and a compatible iPhone to feel the haptics.

| [Signal](Signal/Signal.xcodeproj) | [Postmark](Postmark/Postmark.xcodeproj) |
| --- | --- |
| <img src="Previews/signal.webp" width="300" alt="Gull Rock lighthouse and a choice of two radio replies"> | <img src="Previews/postmark.webp" width="300" alt="An illustrated postcard from Cefalù and its sentiment score"> |
| Follow a midnight radio call through eight paths to four endings. | Write and save illustrated postcards. Compare the tone of a joyful swim and a sad departure. |

The images are SwiftUI previews. Both apps support iOS 16 and later.

## Signal

Ask for the caller’s call sign, then check the log. Replay and sweep the bay
instead. [Transmission](Signal/Signal/Transmission.swift) defines the branches
and the author’s cues. [TransmissionAnalyzer](Signal/Signal/TransmissionAnalyzer.swift)
maps each passage to suspense and impact. [Radio](Signal/Signal/Radio.swift)
keeps one session for the story and limits the heartbeat to four seconds.

## Postmark

Choose a print, write an English paragraph and save it to the local album.
[ToneReader](Postmark/Postmark/ToneReader.swift) runs on-device sentiment
analysis with optional haptics. [PostcardArchive](Postmark/Postmark/Postcard.swift)
stores the cards and restores them on launch.

## QualiaExample

For a single-screen integration, open [QualiaExample](QualiaExample/QualiaExample.xcodeproj)
and start with [ContentView](QualiaExample/QualiaExample/ContentView.swift).
Try the same text with haptics on and off.

## Tests

Run `swift test --package-path Examples` from the repository root on macOS.
The tests cover all story paths, playback commands, reduced motion, disabled
feedback, input validation and local archive persistence.
