# Changelog

## 5.0.0

This release changes how SwiftUI screens observe sentiment feedback.
Apps using `from: "4.0.0"` stay on 4.x until they opt into version 5.

### Breaking changes

- All products now require iOS 17 or macOS 14. Apps targeting iOS 16 or
  macOS 13 can stay on [4.0.0](https://github.com/QualiaKit/QualiaKit/tree/4.0.0).
- `SentimentFeedback` adopts Observation. Use `@State` in SwiftUI and switch on
  `feedback.state` to handle setup, analysis, and cleanup. A completed analysis
  includes the score, full response, and playback outcome even if the pulse failed.
  The previous properties and Combine publishers are removed.
  See [Migrating SentimentFeedback from 4.x](README.md#migrating-sentimentfeedback-from-4x).

### Other changes

- The README and example app show how to display a score when only playback
  fails and when to retry setup. The public consumer tests compile the Quick Start.
- Removed source documentation comments, including the descriptions shown
  in Xcode Quick Help.
- Moved fixture generators and legacy model verification to [Tools](Tools/README.md).

Haptic comfort on a physical iPhone and output parity with the pinned legacy
model remain unverified.

## [4.0.0](https://github.com/QualiaKit/QualiaKit/tree/4.0.0) — 2026-12-24

This is the first stable release of the new `QualiaKit` API.
[See the 4.0.0 Quick Start](https://github.com/QualiaKit/QualiaKit/blob/4.0.0/README.md#quick-start) or follow the
[migration guide](https://qualiakit.github.io/QualiaDocs/guides/migration/)
for existing `Qualia` and `QualiaBert` apps. Both legacy products remain available.

- Use `SentimentFeedback` and `.sentimentFeedback(_:)` to score an English
  paragraph on device. SwiftUI manages playback and cancellation as the screen
  becomes active or inactive. Analysis also works without haptic hardware.
- Use `QualiaSession` to retain context across inputs and customize reactions.
  Test those reactions with recording renderers and a controlled clock in `QualiaTesting`.
- Connect your own model through `QualiaCoreML`. The package includes no trained
  model or private vocabulary. The built-in analyzer needs no model download.
- Try the [QualiaExample app](README.md#run-the-example-app) for a complete
  SwiftUI screen. The public consumer tests compile the Quick Start.
- Explicitly setting `minimumSignalConfidence` to zero now permits heartbeat
  startup without a confidence field. Positive thresholds retain their existing
  behavior. Fresh positive evidence and all playback bounds remain required.
- Move fixture tools and public consumer checks beside tests. Remove research,
  device lab, documentation generation and release tooling from the library.
- Retire the experimental bundled BERT demo. Its assets and notices remain in
  the author’s archive and repository history.

The maintainer approved 4.0.0 with two checks still open. Haptic comfort on a
physical iPhone and output parity with the pinned legacy model remain unverified.

## 0.1.0-dev.1 — 2026-10-28

To reproduce an integration with this development snapshot, pin `0.1.0-dev.1`
exactly. For new integrations, see the [installation guide](README.md#installation).

- Export `QualiaCoreML` from the root repository package, alongside `QualiaKit`,
  so applications can resolve both products from one tagged dependency.
- Add a reusable `BertQualiaAnalyzer` for compatible Core ML BERT sequence
  classifiers, with external tokenizer assets, context and label mappings.
- Keep private models and research outside Git; public fixtures contain only
  synthetic arithmetic. Model quality and physical iPhone 11 cost remain unqualified.
- Update public examples to use the root product. Preserve the previous legacy
  model build attestation and record the Xcode 27.1 verification failure without
  changing golden outputs or calibration; full release parity remains pending.

### New runtime preview

- Stateful `QualiaKit`, public `QualiaTesting` doubles, and the separate local
  `QualiaCoreML` adapter support explicit language, bounded context, cancellation,
  owned haptic playback and redacted diagnostics.
- Compiled SentimentPreview and scripted LivingStory examples, SwiftUI lifecycle
  guidance and compiler-derived DocC cover the public integration path.
- Release tooling adds exact-source evidence checks, API inventories, atomic
  bundles, governance and an opt-in pilot feedback/shadow comparison example.

### Migrating from the legacy products

The `Qualia` and `QualiaBert` call sites are not source-compatible with the
session API. Retain one session, submit accepted fragments with unique IDs,
explicit language and bounded context, handle typed failures, and await
suspension or reset at lifecycle boundaries. Legacy model transforms and
golden fixtures remain frozen.

## Legacy history

Earlier releases are recorded in the repository's immutable tags and
[GitHub release history](https://github.com/QualiaKit/QualiaKit/releases).
This changelog does not retroactively reinterpret those versions as the new runtime.
