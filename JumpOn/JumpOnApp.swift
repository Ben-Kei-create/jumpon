import SwiftUI
import Foundation

@main
struct JumpOnApp: App {
    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-jumpon-ui-large-text") {
                RootView().dynamicTypeSize(.accessibility3)
            } else {
                RootView()
            }
            #else
            RootView()
            #endif
        }
    }
}
