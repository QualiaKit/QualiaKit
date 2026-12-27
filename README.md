<div align="center">

# QualiaKit

**Haptic feedback that responds to text.**

Turn an English paragraph into a sentiment score and a short haptic pulse in Swift.
Use the built-in on-device analyzer or supply your own analyzer and reaction rules.

<p>
  <a href="https://qualiakit.github.io/QualiaDocs/"><img src="https://img.shields.io/badge/Docs-QualiaDocs-0969DA" alt="QualiaDocs"></a>
  <img src="https://img.shields.io/badge/Swift-5.9%2B-F05138?logo=swift&logoColor=white" alt="Swift 5.9+">
  <img src="https://img.shields.io/badge/Platforms-iOS%2017%2B%20%7C%20macOS%2014%2B-6e7781" alt="iOS 17+ | macOS 14+">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-2da44e" alt="MIT License"></a>
</p>

<p>
  <a href="https://qualiakit.github.io/QualiaDocs/"><strong>Documentation</strong></a> ·
  <a href="https://swiftpackageindex.com/QualiaKit/QualiaKit">Swift Package Index</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#quick-start">Quick Start</a> ·
  <a href="#sample-apps">Sample Apps</a> ·
  <a href="#modules-and-customization">Modules</a>
</p>

</div>

![QualiaKit visual demo](qualia-demo.gif)

<sub>This demo shows an earlier version of QualiaKit. The Quick Start uses QualiaKit 5.0.0.</sub>

## Why QualiaKit?

- **On-device analysis.** Apple Natural Language scores English text without a server, API key, or separate model download.
- **SwiftUI lifecycle.** The view modifier sets up feedback, cancels pending work, and stops playback when the screen becomes inactive.
- **Custom reactions.** Use a session to keep context across passages, connect a Core ML model, or test playback with a recording renderer.

<a name="install"></a>

## Installation

QualiaKit 5.0.0 requires **Swift 5.9+** and **iOS 17+ or macOS 14+** for all products.

In Xcode, choose **File → Add Package Dependencies** and paste the URL below.
Select **Up to Next Major Version** starting at `5.0.0` and add the **QualiaKit**
product to your app target.

```text
https://github.com/QualiaKit/QualiaKit.git
```

In `Package.swift`, add this entry to the package’s `dependencies` array.

```swift
.package(url: "https://github.com/QualiaKit/QualiaKit.git", from: "5.0.0")
```

Add `.product(name: "QualiaKit", package: "QualiaKit")` to your target’s dependencies.

## Quick Start

Add this SwiftUI screen to your app and present `FeedbackView()`.

```swift
import SwiftUI
import QualiaKit

@MainActor
struct FeedbackView: View {
    @State private var feedback = SentimentFeedback()
    @State private var text = "This is a wonderful, joyful day!"

    var body: some View {
        Form {
            TextField("One English paragraph", text: $text, axis: .vertical)
            Button("Analyze and feel") {
                Task { await feedback.analyze(text) }
            }
            .disabled(!feedback.state.canAnalyze)

            switch feedback.state {
            case .inactive, .ready:
                EmptyView()
            case .preparing:
                ProgressView("Preparing…")
            case .analyzing:
                ProgressView("Analyzing…")
            case .completed(let analysis):
                Text("Sentiment: \(Int((analysis.score * 100).rounded()))/100")
                switch analysis.playback {
                case .played: Text("Pulse played.")
                case .notPlayed: Text("No pulse.")
                case .failed(let error):
                    Text("Pulse failed: \(String(describing: error))")
                    Button("Retry setup") { feedback.reset() }
                }
            case .analysisFailed(let error):
                Text("Analysis failed: \(String(describing: error))")
            case .setupFailed(let error), .cleanupFailed(let error):
                Text("Feedback unavailable: \(String(describing: error))")
                Button("Retry setup") { feedback.reset() }
            }
            if !feedback.supportsHaptics {
                Text("Analysis works here. Feel the pulse on a compatible iPhone.")
            }
        }
        .sentimentFeedback(feedback)
    }
}
```

### How input maps to feedback

Each call analyzes one nonblank English paragraph of up to **4,000 characters**.
The score describes the text’s tone. The screen multiplies `analysis.score` by
100 and rounds it for display.

| Example score | Display | Pulse on a compatible iPhone |
| --- | --- | --- |
| `0.80` (positive) | 80/100 | Sharper pulse |
| `0.50` (neutral) | 50/100 | No pulse |
| `0.20` (negative) | 20/100 | Softer pulse |

The [default policy](Sources/QualiaKit/Reaction/SentimentPulsePolicy.swift) uses
the unrounded score. It plays a pulse when the distance from `0.5` is at least
`0.15`. Greater distance increases intensity in either direction.

> [!NOTE]
> Analysis still runs on macOS, in the iOS Simulator, and with haptics disabled.
> Some simulators return no numeric sentiment. Use a compatible iPhone to feel the pulse.

<a name="run-the-example"></a>

<a name="run-the-example-app"></a>

## Sample apps

Open [Signal](Examples/Signal/Signal.xcodeproj) or [Postmark](Examples/Postmark/Postmark.xcodeproj)
in **Xcode 16.4+** and run the matching scheme on iOS 17 or later. Both apps use the
QualiaKit 5.0.0 package in this checkout.

- In Signal, choose how to answer a midnight radio call. [Radio.swift](Examples/Signal/Signal/Radio.swift)
  keeps one session across the story.
- In Postmark, compare the tone of two postcards. [ToneReader.swift](Examples/Postmark/Postmark/ToneReader.swift)
  shows the score even when playback fails.

See the [screenshots and walkthroughs](https://qualiakit.github.io/QualiaDocs/examples/).

<a name="other-integrations"></a>
<a name="custom-models-and-reactions"></a>
<a name="advanced-integration"></a>

## Modules and customization

| Product or API | Use it for | Reference |
| --- | --- | --- |
| `QualiaKit` · `SentimentFeedback` | On-device English sentiment and SwiftUI lifecycle | [Quick Start](#quick-start) |
| `QualiaKit` · `QualiaSession` | Custom analyzers, context across inputs, and reaction policies | [Narrative guide](https://qualiakit.github.io/QualiaDocs/guides/narrative/) |
| `QualiaCoreML` | Your own Core ML or BERT model and tokenizer assets | [Integration guide](Packages/QualiaCoreML/README.md) |
| `QualiaTesting` | Synthetic analyzers, recording renderers, and a controllable clock | [Consumer tests](Tests/Consumer/Tests/ConsumerTests) |
| `Qualia` and `QualiaBert` | Legacy sentiment APIs | [Qualia](Sources/Qualia) · [QualiaBert](Sources/QualiaBert) |

<details>
<summary><strong>SwiftUI, UIKit, and error handling</strong></summary>

- Keep one `SentimentFeedback` instance per screen. Attach `.sentimentFeedback(feedback)` once to the outer view. A new analysis cancels the previous one. Leaving the screen stops playback, and returning does not replay earlier text.
- Temporary inactivity retains a successful result in `.inactive(previous:)` and `.preparing(previous:)`. Leaving the screen clears it.
- Add `Toggle("Haptics", isOn: $feedback.hapticsEnabled)` to let users disable vibration. Changing the setting cancels pending work and clears the previous result.
- In UIKit, retain the feedback object. Call `setActive(true)` while the screen is visible and the app is active. Call `setActive(false)` otherwise.

</details>

<details>
<summary><strong>Custom analyzers, sessions, and legacy modules</strong></summary>

Implement `QualiaAnalyzing` and connect it to a renderer with
`QualiaSession.configured(analyzer:renderer:configuration:)`. Choose a policy
that matches the signals your analyzer provides. For example, Signal supplies
suspense cues from its script. The built-in analyzer only scores sentiment.

- Retain the session across inputs and use unique input IDs. Keep separate sessions for drafts and accepted story text.
- Serialize lifecycle calls and await `suspend()`, `resume()`, and `reset()`. Handle thrown errors and `response.execution.failure`.
- Supply your own trained models and check the licenses for external models and datasets. The repository’s MIT license covers the code.
- The legacy `Qualia` and `QualiaBert` APIs are not source-compatible with `QualiaKit`.

</details>

## Privacy and accessibility

The built-in analyzer makes no network requests and collects no analytics.
Review how any custom analyzers and diagnostic sinks handle text.

Show a visible result alongside haptics and let users disable vibration.
Respect Reduce Motion and limit the duration of continuous effects.

---

<div align="center">

[**Documentation**](https://qualiakit.github.io/QualiaDocs/) ·
[Changelog](CHANGELOG.md) ·
[Contributing](CONTRIBUTING.md) ·
[Tests](Tests) ·
[Tools](Tools/README.md) ·
[Support](SUPPORT.md) ·
[Security](SECURITY.md) ·
[MIT License](LICENSE)

</div>
