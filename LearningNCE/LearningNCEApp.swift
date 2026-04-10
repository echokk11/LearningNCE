import SwiftUI
import AVFoundation

@main
struct LearningNCEApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                NavigationStack {
                    TabView {
                        ContentView()
                            .tabItem {
                                Label("课程", systemImage: "books.vertical")
                            }
                        VocabView()
                            .tabItem {
                                Label("生词本", systemImage: "star.fill")
                            }
                    }
                    .tint(.white)
                    .toolbarBackground(.hidden, for: .tabBar)
                }

                if showSplash {
                    SplashView()
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .onAppear {
                let appearance = UITabBarAppearance()
                appearance.configureWithOpaqueBackground()
                appearance.backgroundColor = UIColor(white: 0.06, alpha: 0.95)
                UITabBar.appearance().standardAppearance = appearance
                UITabBar.appearance().scrollEdgeAppearance = appearance

                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                    withAnimation(.easeOut(duration: 0.4)) {
                        showSplash = false
                    }
                }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background, .inactive:
                try? AVAudioSession.sharedInstance().setActive(true)
            case .active:
                try? AVAudioSession.sharedInstance().setActive(true)
            @unknown default:
                break
            }
        }
    }
}

struct SplashView: View {
    var body: some View {
        ZStack {
            // 上蓝下绿，淡色渐变
            LinearGradient(
                colors: [
                    Color(red: 0.55, green: 0.78, blue: 0.98),
                    Color(red: 0.60, green: 0.92, blue: 0.76)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Text("你又能进步一点点")
                .font(.system(size: 26, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
        }
    }
}
