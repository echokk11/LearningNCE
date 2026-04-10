import Foundation

enum SubtitleMode: Int, CaseIterable, Identifiable {
    case both, english, chinese, off
    var id: Int { self.rawValue }
    
    var title: String {
        switch self {
        case .both: return "Bilingual (双语)"
        case .english: return "English Only"
        case .chinese: return "Chinese Only"
        case .off: return "Off"
        }
    }
}

enum PlaybackMode: Int, CaseIterable, Identifiable {
    case stop, repeatSingle, sequential
    var id: Int { self.rawValue }
    
    var icon: String {
        switch self {
        case .stop: return "stop.circle"
        case .repeatSingle: return "repeat.1"
        case .sequential: return "repeat"
        }
    }
    
    var title: String {
        switch self {
        case .stop: return "Stop after this"
        case .repeatSingle: return "Repeat Single"
        case .sequential: return "Play Sequential"
        }
    }
}

struct Lesson: Identifiable, Hashable {
    let id: String
    let level: String
    let title: String
    let audioURL: URL
    let lrcURL: URL?
}

extension Notification.Name {
    static let lessonCompleted = Notification.Name("lessonCompleted")
    static let vocabUpdated = Notification.Name("vocabUpdated")
}

struct VocabEntry: Identifiable, Codable, Equatable {
    let id: UUID
    let english: String
    let chinese: String
    let lessonTitle: String
    let lessonLevel: String
    let addedAt: Date

    init(english: String, chinese: String, lessonTitle: String, lessonLevel: String) {
        self.id = UUID()
        self.english = english
        self.chinese = chinese
        self.lessonTitle = lessonTitle
        self.lessonLevel = lessonLevel
        self.addedAt = Date()
    }
}

struct LyricLine: Identifiable, Hashable {
    let id = UUID()
    let time: TimeInterval
    let text: String
    
    var components: [String] {
        let textToSplit = text.replacingOccurrences(of: "｜", with: "|")
        return textToSplit.components(separatedBy: "|")
    }
    
    var englishText: String? {
        let parsed = components.first?.trimmingCharacters(in: .whitespacesAndNewlines)
        return parsed?.isEmpty == true ? nil : parsed
    }
    
    var chineseText: String? {
        if components.count > 1 {
            let parsed = components.last?.trimmingCharacters(in: .whitespacesAndNewlines)
            return parsed?.isEmpty == true ? nil : parsed
        }
        return nil
    }
}
