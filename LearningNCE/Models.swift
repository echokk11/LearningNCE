import Foundation

struct Lesson: Identifiable, Hashable {
    let id: String
    let level: String
    let title: String
    let audioURL: URL
    let lrcURL: URL?
}

struct LyricLine: Identifiable, Hashable {
    let id = UUID()
    let time: TimeInterval
    let text: String
}
