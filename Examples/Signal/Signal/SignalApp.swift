import SwiftUI

@main
struct SignalApp: App {
    var body: some Scene {
        WindowGroup {
            Receiver()
                .preferredColorScheme(.dark)
                .tint(.amber)
        }
    }
}
