# QualiaKit sample apps

Open a project in Xcode 16.4 or newer and select the scheme with the same name.
Each app uses the Swift package at the root of this checkout. Keep the directory
structure intact. Run on a simulator to see results, or choose a signing team
and a compatible iPhone to feel the haptics.

| [Signal](Signal/Signal.xcodeproj) | [Postmark](Postmark/Postmark.xcodeproj) | [QualiaExample](QualiaExample/QualiaExample.xcodeproj) |
| --- | --- | --- |
| <img src="Previews/signal.webp" width="260" alt="A watchful lighthouse and a choice of two radio replies"> | <img src="Previews/postmark.webp" width="260" alt="A postcard from Cefalù and its sentiment score"> | <img src="Previews/qualia-example.webp" width="260" alt="An orange mascot above an editable speech bubble"> |
| [Receiver.swift](Signal/Signal/Receiver.swift) layers the cover art over the title and draws the suspense waveform. | [PostcardView.swift](Postmark/Postmark/PostcardView.swift) lays out the photo, tape and note. | [ContentView.swift](QualiaExample/QualiaExample/ContentView.swift) puts the editor and result in one speech bubble. |

The screenshots come from iPhone 17 Pro and iPhone 17 simulators running iOS 26.5.
All three apps support iOS 16 and later. When copying a view into another project,
include its image sets from the app’s `Assets.xcassets` catalog.

## Signal

Ask for the caller’s call sign, then check the log. Replay and sweep the bay
instead. [Transmission](Signal/Signal/Transmission.swift) defines the branches
and the author’s cues. [TransmissionAnalyzer](Signal/Signal/TransmissionAnalyzer.swift)
maps each passage to suspense and impact. [Radio](Signal/Signal/Radio.swift)
keeps one session for the story and limits the heartbeat to four seconds.

## Postmark

Swipe the photo or use the arrows to change cards. Tap the grid to
open your album or the plus button to choose a photo and write an English paragraph.
The ellipsis menu contains edit, delete and supported haptic controls.
[TravelPhoto](Postmark/Postmark/TravelPhoto.swift) pairs each photo with a sticker
and colors. The plane on the dotted route marks the score from 0 to 100.
[ToneReader](Postmark/Postmark/ToneReader.swift) runs on-device sentiment
analysis with optional haptics. [PostcardArchive](Postmark/Postmark/Postcard.swift)
stores the cards and restores them on launch.

Some simulators return no numeric sentiment. On those simulators the app labels
its estimate “Simulator word list” and shows how many words matched.
[WordBalance](Postmark/Postmark/WordBalance.swift) adds one to each count and
divides the positive count by the total. The first note has two positive matches
and zero negative matches, giving 3/4. The estimate ignores context and negation.
On iPhone, the app always uses Apple Natural Language.

## Photography

Both apps bundle the photos for offline use. The photographs are available
under the [Unsplash License](https://unsplash.com/license).

| App | Photo | Photographer |
| --- | --- | --- |
| Signal | Lighthouse | [Thanh Nguyen](https://unsplash.com/photos/lighthouse-standing-in-stormy-ocean-waves-under-cloudy-sky--TsFTXQ4OGY) |
| Signal | Undertow | [Iain](https://unsplash.com/photos/ocean-waves-crashing-against-dark-rocks-naVr1Z6xM3E) |
| Signal | Breakwater | [Marcus Woodbridge](https://unsplash.com/photos/big-waves-crashing-on-lighthouse-during-daytime-cWQDPiVe5yo) |
| Postmark | Cefalù | [Jordan Durzi](https://unsplash.com/photos/beach-with-umbrellas-and-buildings-along-the-coast-GKE6keADNJA) |
| Postmark | Zermatt | [Cedric Letsch](https://unsplash.com/photos/red-train-with-matterhorn-mountain-in-background-uNxBuqboM20) |
| Postmark | Arles | [Artem R](https://unsplash.com/photos/an-empty-street-in-an-old-town-with-a-gate-tJiIP0fWxeQ) |

## QualiaExample

For a single-screen integration, open [QualiaExample](QualiaExample/QualiaExample.xcodeproj)
and start with [ContentView](QualiaExample/QualiaExample/ContentView.swift).
Try the same text with haptics on and off. Some simulators return no score.
In that case, the speech bubble displays an explanation. Try the text on an iPhone.

## Tests

Run `swift test --package-path Examples` from the repository root on macOS.
The tests cover all story paths, playback commands, reduced motion, disabled
feedback, input validation and local archive persistence.
