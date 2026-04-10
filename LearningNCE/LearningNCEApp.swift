import SwiftUI
import AVFoundation

@main
struct LearningNCEApp: App {
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .onChange(of: scenePhase) { phase in
            switch phase {
            case .background, .inactive:
                // Keep audio session active when going to background
                try? AVAudioSession.sharedInstance().setActive(true)
            case .active:
                try? AVAudioSession.sharedInstance().setActive(true)
            @unknown default:
                break
            }
        }
    }
}
