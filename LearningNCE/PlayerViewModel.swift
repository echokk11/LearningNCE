import AVFoundation
import Foundation

final class PlayerViewModel: ObservableObject {
    @Published var isPlaying = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var currentLineIndex: Int = 0
    
    @Published var isLooping = false {
        didSet {
            audioPlayer?.numberOfLoops = isLooping ? -1 : 0
        }
    }
    @Published var subtitleMode: SubtitleMode = .both

    let lesson: Lesson
    let lyrics: [LyricLine]

    private var audioPlayer: AVAudioPlayer?
    private var timer: Timer?

    init(lesson: Lesson) {
        self.lesson = lesson
        self.lyrics = lesson.lrcURL.map(LRCParser.parse) ?? []
        configureAudioSession()
        loadAudio()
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
    
    func toggleLoop() {
        isLooping.toggle()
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

    private func loadAudio() {
        do {
            audioPlayer = try AVAudioPlayer(contentsOf: lesson.audioURL)
            audioPlayer?.prepareToPlay()
            audioPlayer?.numberOfLoops = isLooping ? -1 : 0
            duration = audioPlayer?.duration ?? 0
        } catch {
            audioPlayer = nil
        }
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

        if !audioPlayer.isPlaying {
            isPlaying = false
            timer?.invalidate()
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
