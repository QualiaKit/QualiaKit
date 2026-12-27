struct Reply: Sendable {
    let title: String
    let destination: Transmission

    init(_ title: String, _ destination: Transmission) {
        self.title = title
        self.destination = destination
    }
}

struct Passage: Sendable {
    let time: String
    let title: String
    let text: String
    let suspense: Float
    let impact: Float?
    let replies: [Reply]

    init(time: String, title: String, text: String, suspense: Float, impact: Float? = nil, replies: [Reply] = []) {
        self.time = time
        self.title = title
        self.text = text
        self.suspense = suspense
        self.impact = impact
        self.replies = replies
    }
}

enum Transmission: String, CaseIterable, Sendable {
    case nightWatch, callSign, secondLight, lastEntry, crossing, reflection
    case lowTide, timeLoop, homecoming, reliefKeeper

    static let endings = allCases.filter { $0.passage.replies.isEmpty }

    var passage: Passage {
        switch self {
        case .nightWatch:
            return Passage(
                time: "23:56",
                title: "The night watch",
                text: "Your last shift at Gull Rock. The radio crackles. “Kill the light at midnight.” Your sister’s voice. Eleven years since she went down with her boat.",
                suspense: 0.35,
                replies: [
                    Reply("Ask for her call sign", .callSign),
                    Reply("Sweep the bay with the lamp", .secondLight)
                ]
            )
        case .callSign:
            return Passage(
                time: "23:57",
                title: "Little Tern",
                text: "“Little Tern,” she says. “Check the log.” It falls open to the night she vanished. The ink on the page is still wet.",
                suspense: 0.74,
                impact: 0.8,
                replies: [
                    Reply("Read the last entry", .lastEntry),
                    Reply("Ask where she is", .crossing)
                ]
            )
        case .secondLight:
            return Passage(
                time: "23:57",
                title: "A second light",
                text: "A trawler blinks back at you. Beneath its hull, a second lighthouse shines straight up from the seabed.",
                suspense: 0.82,
                impact: 0.9,
                replies: [
                    Reply("Hail the trawler", .crossing),
                    Reply("Aim the lamp straight down", .reflection)
                ]
            )
        case .lastEntry:
            return Passage(
                time: "23:59",
                title: "In your hand",
                text: "“I lit the reef by mistake. She followed the light onto the rocks.” The next line is blank. The pen twitches between your fingers.",
                suspense: 0.92,
                replies: [
                    Reply("Write “lamp out”", .lowTide),
                    Reply("Strike out the whole entry", .timeLoop)
                ]
            )
        case .crossing:
            return Passage(
                time: "23:59",
                title: "No stars",
                text: "“Halfway home. No stars here.” Two taps on the radio. “Can you light the old pier instead? The reef is right below the tower.”",
                suspense: 0.87,
                impact: 0.82,
                replies: [
                    Reply("Shine the lamp on the pier", .homecoming),
                    Reply("Switch off the light", .lowTide)
                ]
            )
        case .reflection:
            return Passage(
                time: "23:59",
                title: "Under the glass",
                text: "Someone in your coat leans out of the drowned tower and waves. A folded chart slips under your door. It bears tomorrow’s date.",
                suspense: 1,
                impact: 0.96,
                replies: [
                    Reply("Unfold the chart", .reliefKeeper),
                    Reply("Shutter the lamp", .lowTide)
                ]
            )
        case .lowTide:
            return Passage(
                time: "06:05",
                title: "Low tide",
                text: "No light. Only the tide. At dawn you find a line of small boot prints climbing the wet sand. They stop at your door.",
                suspense: 0.14
            )
        case .timeLoop:
            return Passage(
                time: "23:56",
                title: "Four minutes",
                text: "The ink runs. The clock slips back to 23:56. Your own voice comes over the radio, begging the next keeper to put the pen down.",
                suspense: 0.22,
                impact: 0.88
            )
        case .homecoming:
            return Passage(
                time: "00:00",
                title: "A safe berth",
                text: "A rope whistles past your ear. Your sister steps onto the pier, eleven years younger than you, and hands you a cup of tea. Still warm.",
                suspense: 0.02
            )
        case .reliefKeeper:
            return Passage(
                time: "00:00",
                title: "Relief keeper",
                text: "The chart marks your new post on the seabed. The other keeper takes your keys. You draw a breath and find you can breathe salt water.",
                suspense: 0.18,
                impact: 0.94
            )
        }
    }
}
