import SwiftUI

@main
struct SignalApp: App {
    var body: some Scene {
        WindowGroup {
            Receiver()
                .tint(.frequency)
        }
    }
}
