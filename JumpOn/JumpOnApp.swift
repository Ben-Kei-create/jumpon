import SwiftUI

@main
struct JumpOnApp: App {
    @StateObject var gameSettings = GameSettings()

    var body: some Scene {
        WindowGroup {
            MapView()
                .environmentObject(gameSettings)
        }
    }
}
