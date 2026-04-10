import Foundation
import SwiftUI
import Combine

final class PlayerViewModel: ObservableObject {
    @Published var playbackMode: PlaybackMode {
        didSet {
            UserDefaults.standard.set(playbackMode.rawValue, forKey: "LN_PlaybackMode")
        }
    }
    
    @Published var subtitleMode: SubtitleMode {
        didSet {
            UserDefaults.standard.set(subtitleMode.rawValue, forKey: "LN_SubtitleMode")
        }
    }

    @ObservedObject private var manager = PlayerManager.shared
    private var cancellables = Set<AnyCancellable>()

    init(lesson: Lesson, allLessons: [Lesson]) {
        // Subtitle mode logic
        if UserDefaults.standard.object(forKey: "LN_SubtitleMode") == nil {
            self.subtitleMode = .english
        } else {
            let savedMode = UserDefaults.standard.integer(forKey: "LN_SubtitleMode")
            self.subtitleMode = SubtitleMode(rawValue: savedMode) ?? .english
        }
        
        // Playback mode logic
        let savedPlayback = UserDefaults.standard.integer(forKey: "LN_PlaybackMode")
        self.playbackMode = PlaybackMode(rawValue: savedPlayback) ?? .stop
        
        manager.setup(lesson: lesson, allLessons: allLessons)
        
        // Sync manager changes to trigger UI updates
        manager.objectWillChange
            .sink { [weak self] in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }

    func playPause() { manager.playPause() }
    func next() { manager.next() }
    func previous() { manager.previous() }
    func seek(to time: TimeInterval) { manager.seek(to: time) }
    
    func togglePlaybackMode() {
        let all = PlaybackMode.allCases
        let nextIndex = (playbackMode.rawValue + 1) % all.count
        playbackMode = all[nextIndex]
    }
    
    var isPlaying: Bool { manager.isPlaying }
    var currentTime: TimeInterval { manager.currentTime }
    var duration: TimeInterval { manager.duration }
    var currentLineIndex: Int { manager.currentLineIndex }
    var currentLesson: Lesson { manager.currentLesson ?? Lesson(id: "err", level: "", title: "", audioURL: URL(fileURLWithPath: ""), lrcURL: nil) }
    var lyrics: [LyricLine] { manager.getLyrics() }
}
