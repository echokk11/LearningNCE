import SwiftUI

struct ContentView: View {
    private let lessons = LessonLoader.loadLessons()
    @State private var completedLessons: Set<String> = []
    @ObservedObject private var player = PlayerManager.shared

    var body: some View {
        ZStack {
            MeshGradientBackground()
                .ignoresSafeArea()

            if lessons.isEmpty {
                VStack(spacing: 12) {
                    Text("No lessons found in bundle AppResources.")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text("Add the AppResources folder to the app target.")
                        .foregroundStyle(.white.opacity(0.6))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    List {
                        ForEach(groupedLessons, id: \.level) { group in
                            Section {
                                ForEach(group.lessons) { lesson in
                                    let isCurrentlyPlaying = player.currentLesson?.id == lesson.id
                                    NavigationLink {
                                        PlayerView(lesson: lesson, allLessons: lessons)
                                    } label: {
                                        HStack {
                                            Text(lesson.title)
                                                .font(.headline)
                                                .foregroundStyle(completedLessons.contains(lesson.id) ? .white.opacity(0.3) : .white)
                                            Spacer()
                                            if isCurrentlyPlaying {
                                                Image(systemName: "waveform")
                                                    .font(.caption)
                                                    .foregroundStyle(.white.opacity(0.85))
                                                    .symbolEffect(.variableColor.iterative.reversing, isActive: player.isPlaying)
                                            } else if completedLessons.contains(lesson.id) {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .font(.caption)
                                                    .foregroundStyle(.white.opacity(0.3))
                                            }
                                        }
                                        .padding(.vertical, 8)
                                    }
                                    .id(lesson.id)
                                    .listRowBackground(
                                        isCurrentlyPlaying
                                            ? Color.white.opacity(0.18)
                                            : Color.white.opacity(0.1)
                                    )
                                    .listRowSeparator(.hidden)
                                }
                            } header: {
                                Text(group.level)
                                    .font(.title3.weight(.bold))
                                    .foregroundStyle(.white.opacity(0.8))
                                    .padding(.bottom, 8)
                            }
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .listStyle(.insetGrouped)
                    .environment(\.colorScheme, .dark)
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            if let lastID = UserDefaults.standard.string(forKey: "LN_LastPlayedLessonID") {
                                withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                                    proxy.scrollTo(lastID, anchor: .center)
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Library")
        .navigationBarTitleDisplayMode(.large)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbarBackground(.hidden, for: .navigationBar)
        .onAppear(perform: loadCompletionData)
        .onReceive(NotificationCenter.default.publisher(for: .lessonCompleted)) { _ in
            loadCompletionData()
        }
    }
    
    private func loadCompletionData() {
        let completed = UserDefaults.standard.stringArray(forKey: "LN_CompletedLessons") ?? []
        completedLessons = Set(completed)
    }

    private var groupedLessons: [(level: String, lessons: [Lesson])] {
        let groups = Dictionary(grouping: lessons, by: { $0.level })
        return groups
            .sorted(by: { $0.key < $1.key })
            .map { (level: $0.key, lessons: $0.value.sorted(by: { $0.title < $1.title })) }
    }
}

// Reuse the MeshGradientBackground directly to match perfectly.
// Ensure it doesn't conflict by leaving it defined in PlayerView exactly as it is since it's internal to the module, or make it accessible if it's private.
// Actually MeshGradientBackground is public/internal in PlayerView.swift, so it's directly accessible here!

#Preview {
    ContentView()
}

