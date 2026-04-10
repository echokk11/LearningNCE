import Foundation

enum LessonLoader {
    static func loadLessons() -> [Lesson] {
        guard let baseURL = Bundle.main.resourceURL?.appendingPathComponent("AppResources", isDirectory: true) else {
            return []
        }

        let fileManager = FileManager.default
        let levelURLs = (try? fileManager.contentsOfDirectory(
            at: baseURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )) ?? []

        var lessons: [Lesson] = []

        for levelURL in levelURLs.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
            let isDirectory = (try? levelURL.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            guard isDirectory else { continue }

            let files = (try? fileManager.contentsOfDirectory(
                at: levelURL,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            )) ?? []

            var mp3s: [String: URL] = [:]
            var lrcs: [String: URL] = [:]

            for fileURL in files {
                let ext = fileURL.pathExtension.lowercased()
                let baseName = fileURL.deletingPathExtension().lastPathComponent
                if ext == "mp3" {
                    mp3s[baseName] = fileURL
                } else if ext == "lrc" {
                    lrcs[baseName] = fileURL
                }
            }

            for baseName in mp3s.keys.sorted() {
                guard let audioURL = mp3s[baseName] else { continue }
                let lesson = Lesson(
                    id: "\(levelURL.lastPathComponent)::\(baseName)",
                    level: levelURL.lastPathComponent,
                    title: baseName,
                    audioURL: audioURL,
                    lrcURL: lrcs[baseName]
                )
                lessons.append(lesson)
            }
        }

        return lessons
    }
}
