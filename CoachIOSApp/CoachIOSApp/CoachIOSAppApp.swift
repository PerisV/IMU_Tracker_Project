import SwiftUI

@main
struct CoachIOSAppApp: App {
    var body: some Scene {
        WindowGroup {
            CoachView()
                .preferredColorScheme(.dark)
        }
    }
}
