import Foundation

enum LRCParser {
    static func parse(from url: URL) -> [LyricLine] {
        guard let raw = try? String(contentsOf: url, encoding: .utf8) else {
            return []
        }
        return parse(from: raw)
    }

    static func parse(from text: String) -> [LyricLine] {
        let pattern = "\\[(\\d{2}):(\\d{2})(?:\\.(\\d{2}))?\\]"
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return []
        }

        var lines: [LyricLine] = []

        for rawLine in text.components(separatedBy: .newlines) {
            let matches = regex.matches(in: rawLine, range: NSRange(rawLine.startIndex..., in: rawLine))
            guard !matches.isEmpty else { continue }

            let lastRange = matches.last!.range
            let textStart = rawLine.index(rawLine.startIndex, offsetBy: lastRange.location + lastRange.length)
            let lyricText = rawLine[textStart...].trimmingCharacters(in: .whitespacesAndNewlines)

            for match in matches {
                let minuteString = substring(rawLine, match.range(at: 1))
                let secondString = substring(rawLine, match.range(at: 2))
                let fractionString = match.numberOfRanges > 3 ? substring(rawLine, match.range(at: 3)) : ""

                let minutes = Double(minuteString) ?? 0
                let seconds = Double(secondString) ?? 0
                let fraction = Double(fractionString) ?? 0
                let time = (minutes * 60) + seconds + (fraction / 100)

                lines.append(LyricLine(time: time, text: lyricText))
            }
        }

        return lines.sorted(by: { $0.time < $1.time })
    }

    private static func substring(_ string: String, _ range: NSRange) -> String {
        guard let swiftRange = Range(range, in: string) else {
            return ""
        }
        return String(string[swiftRange])
    }
}
