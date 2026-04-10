import SwiftUI

struct ContentView: View {
    private let lessons = LessonLoader.loadLessons()

    var body: some View {
        NavigationStack {
            if lessons.isEmpty {
                VStack(spacing: 12) {
                    Text("No lessons found in bundle AppResources.")
                        .font(.headline)
                    Text("Add the AppResources folder to the app target.")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .navigationTitle("Library")
            } else {
                List {
                    ForEach(groupedLessons, id: \.level) { group in
                        Section(group.level) {
                            ForEach(group.lessons) { lesson in
                                NavigationLink {
                                    PlayerView(lesson: lesson)
                                } label: {
                                    Text(lesson.title)
                                }
                            }
                        }
                    }
                }
                .navigationTitle("Library")
            }
        }
    }

    private var groupedLessons: [(level: String, lessons: [Lesson])] {
        let groups = Dictionary(grouping: lessons, by: { $0.level })
        return groups
            .sorted(by: { $0.key < $1.key })
            .map { (level: $0.key, lessons: $0.value.sorted(by: { $0.title < $1.title })) }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
