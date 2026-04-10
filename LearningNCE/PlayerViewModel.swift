import AVFoundation
import Foundation
import SwiftUI

final class PlayerViewModel: ObservableObject {
    @Published var isPlaying = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var currentLineIndex: Int = 0
    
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

    @Published var currentLesson: Lesson
    var lyrics: [LyricLine] = []

    private let lessons: [Lesson]
    private var currentIndex: Int

    private var audioPlayer: AVAudioPlayer?
    private var timer: Timer?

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
        
        self.currentLesson = lesson
        self.lessons = allLessons
        self.currentIndex = allLessons.firstIndex(where: { $0.id == lesson.id }) ?? 0
        
        configureAudioSession()
        loadLesson(lesson, forcePlay: true)
    }

    deinit {
        timer?.invalidate()
    }

    func playPause() {
        guard let audioPlayer else { return }

        if audioPlayer.isPlaying {
            audioPlayer.pause()
            isPlaying = false
            timer?.invalidate()
        } else {
            audioPlayer.play()
            isPlaying = true
            startTimer()
        }
    }
    
    func togglePlaybackMode() {
        let all = PlaybackMode.allCases
        let nextIndex = (playbackMode.rawValue + 1) % all.count
        playbackMode = all[nextIndex]
    }
    
    func next() {
        guard !lessons.isEmpty else { return }
        currentIndex = (currentIndex + 1) % lessons.count
        loadLesson(lessons[currentIndex], forcePlay: true)
    }
    
    func previous() {
        guard !lessons.isEmpty else { return }
        currentIndex = (currentIndex - 1 + lessons.count) % lessons.count
        loadLesson(lessons[currentIndex], forcePlay: true)
    }

    private func loadLesson(_ lesson: Lesson, forcePlay: Bool = false) {
        let shouldPlay = forcePlay || isPlaying
        
        // Save as last played
        UserDefaults.standard.set(lesson.id, forKey: "LN_LastPlayedLessonID")
        
        // Stop current state
        timer?.invalidate()
        audioPlayer?.stop()
        
        self.currentLesson = lesson
        self.lyrics = lesson.lrcURL.map(LRCParser.parse) ?? []
        
        do {
            let player = try AVAudioPlayer(contentsOf: lesson.audioURL)
            player.prepareToPlay()
            player.numberOfLoops = 0 // Handled manually for mode switching
            
            self.audioPlayer = player
            self.duration = player.duration
            self.currentTime = 0
            self.currentLineIndex = 0
            
            if shouldPlay {
                player.play()
                startTimer()
                isPlaying = true
            } else {
                isPlaying = false
            }
        } catch {
            self.audioPlayer = nil
            self.duration = 0.1
            self.currentTime = 0
            self.currentLineIndex = 0
            self.isPlaying = false
        }
    }

    func seek(to time: TimeInterval) {
        guard let audioPlayer else { return }
        audioPlayer.currentTime = max(0, min(time, audioPlayer.duration))
        refreshState()
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default)
        try? session.setActive(true)
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.refreshState()
        }
    }

    private func refreshState() {
        guard let audioPlayer else { return }
        currentTime = audioPlayer.currentTime
        duration = audioPlayer.duration
        currentLineIndex = indexForTime(currentTime)

        // Completion logic: if reached 95%
        if duration > 0 && currentTime / duration > 0.95 {
            markLessonCompleted(currentLesson.id)
        }

        if !audioPlayer.isPlaying {
            isPlaying = false
            timer?.invalidate()
            
            // Check if it naturally ended
            if currentTime >= duration - 0.2 {
                handlePlaybackEnd()
            }
        }
    }
    
    private func handlePlaybackEnd() {
        switch playbackMode {
        case .stop:
            seek(to: 0)
            isPlaying = false
        case .repeatSingle:
            seek(to: 0)
            playPause()
        case .sequential:
            next()
        }
    }
    
    private func markLessonCompleted(_ id: String) {
        var completed = UserDefaults.standard.stringArray(forKey: "LN_CompletedLessons") ?? []
        if !completed.contains(id) {
            completed.append(id)
            UserDefaults.standard.set(completed, forKey: "LN_CompletedLessons")
            NotificationCenter.default.post(name: .lessonCompleted, object: nil)
        }
    }

    private func indexForTime(_ time: TimeInterval) -> Int {
        guard !lyrics.isEmpty else { return 0 }

        if time <= lyrics[0].time {
            return 0
        }
        if time >= lyrics[lyrics.count - 1].time {
            return lyrics.count - 1
        }

        var low = 0
        var high = lyrics.count - 1

        while low <= high {
            let mid = (low + high) / 2
            let midTime = lyrics[mid].time
            if midTime == time {
                return mid
            } else if midTime < time {
                low = mid + 1
            } else {
                high = mid - 1
            }
        }

        return max(0, low - 1)
    }
}
