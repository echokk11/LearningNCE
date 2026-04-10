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
    
    var components: [String] { text.components(separatedBy: "|") }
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
