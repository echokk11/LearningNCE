import AVFoundation
import Foundation
import MediaPlayer
import SwiftUI

final class PlayerManager: NSObject, ObservableObject, AVAudioPlayerDelegate {
    static let shared = PlayerManager()
    
    @Published var isPlaying = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var currentLineIndex: Int = 0
    @Published var currentLesson: Lesson?
    
    private var audioPlayer: AVAudioPlayer?
    private var timer: Timer?
    private var lessons: [Lesson] = []
    private var currentIndex: Int = 0
    private var lyrics: [LyricLine] = []

    override init() {
        super.init()
        configureAudioSession()
        setupRemoteCommands()
        setupInterruptionObserver()
    }

    func setup(lesson: Lesson, allLessons: [Lesson]) {
        if currentLesson?.id == lesson.id { return }
        
        self.lessons = allLessons
        self.currentIndex = allLessons.firstIndex(where: { $0.id == lesson.id }) ?? 0
        loadLesson(lesson, forcePlay: true)
    }

    func playPause() {
        guard let audioPlayer = audioPlayer else { return }
        if audioPlayer.isPlaying {
            audioPlayer.pause()
            isPlaying = false
            stopTimer()
        } else {
            activateAudioSession()
            audioPlayer.play()
            isPlaying = true
            startTimer()
        }
        updateNowPlayingPlaybackState()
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

    func seek(to time: TimeInterval) {
        audioPlayer?.currentTime = time
        refreshState()
        updateNowPlayingInfo()
    }

    private func loadLesson(_ lesson: Lesson, forcePlay: Bool) {
        let shouldPlay = forcePlay || isPlaying
        stopTimer()
        audioPlayer?.stop()
        
        self.currentLesson = lesson
        self.lyrics = lesson.lrcURL.map(LRCParser.parse) ?? []
        UserDefaults.standard.set(lesson.id, forKey: "LN_LastPlayedLessonID")

        do {
            activateAudioSession()
            let player = try AVAudioPlayer(contentsOf: lesson.audioURL)
            player.delegate = self
            player.prepareToPlay()
            self.audioPlayer = player
            self.duration = player.duration
            
            if shouldPlay {
                player.play()
                isPlaying = true
                startTimer()
            } else {
                isPlaying = false
            }
            updateNowPlayingInfo()
        } catch {
            print("Playback error: \(error)")
        }
    }

    private func configureAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.allowBluetooth, .allowBluetoothA2DP])
            // Must activate immediately, not just set category
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Failed to configure audio session: \(error)")
        }
    }

    private func activateAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            print("Failed to activate audio session: \(error)")
        }
    }

    private func setupRemoteCommands() {
        let commandCenter = MPRemoteCommandCenter.shared()
        commandCenter.playCommand.addTarget { [weak self] _ in self?.playPause(); return .success }
        commandCenter.pauseCommand.addTarget { [weak self] _ in self?.playPause(); return .success }
        commandCenter.nextTrackCommand.addTarget { [weak self] _ in self?.next(); return .success }
        commandCenter.previousTrackCommand.addTarget { [weak self] _ in self?.previous(); return .success }
        commandCenter.changePlaybackPositionCommand.addTarget { [weak self] event in
            if let event = event as? MPChangePlaybackPositionCommandEvent {
                self?.seek(to: event.positionTime)
                return .success
            }
            return .commandFailed
        }
    }

    private func updateNowPlayingInfo() {
        guard let lesson = currentLesson else { return }
        var nowPlayingInfo = [String: Any]()
        nowPlayingInfo[MPMediaItemPropertyTitle] = lesson.title
        nowPlayingInfo[MPMediaItemPropertyArtist] = lesson.level
        nowPlayingInfo[MPNowPlayingInfoPropertyElapsedPlaybackTime] = audioPlayer?.currentTime ?? 0
        nowPlayingInfo[MPMediaItemPropertyPlaybackDuration] = audioPlayer?.duration ?? 0
        nowPlayingInfo[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        
        if let image = UIImage(named: "icon_1024") ?? UIImage(named: "AppIcon") {
            nowPlayingInfo[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nowPlayingInfo
    }

    private func updateNowPlayingPlaybackState() {
        var info = MPNowPlayingInfoCenter.default().nowPlayingInfo ?? [:]
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = audioPlayer?.currentTime ?? 0
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    private func setupInterruptionObserver() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAudioInterruption(_:)),
            name: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance()
        )
    }

    @objc private func handleAudioInterruption(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue) else { return }

        switch type {
        case .began:
            // 中断开始（如来电），暂停播放
            if isPlaying {
                audioPlayer?.pause()
                isPlaying = false
                stopTimer()
                updateNowPlayingPlaybackState()
            }
        case .ended:
            // 中断结束，检查是否应该恢复
            let optionsValue = userInfo[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
            let options = AVAudioSession.InterruptionOptions(rawValue: optionsValue)
            if options.contains(.shouldResume) {
                activateAudioSession()
                audioPlayer?.play()
                isPlaying = true
                startTimer()
                updateNowPlayingPlaybackState()
            }
        @unknown default:
            break
        }
    }

    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.refreshState()
        }
        // 加入 .common mode，确保后台和滚动时 timer 正常运行
        RunLoop.main.add(timer!, forMode: .common)
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func refreshState() {
        guard let player = audioPlayer else { return }
        currentTime = player.currentTime
        currentLineIndex = indexForTime(currentTime)
        
        if duration > 0 && currentTime / duration > 0.95 {
            markLessonCompleted(currentLesson?.id ?? "")
        }
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { self.handlePlaybackEnd() }
    }

    private func handlePlaybackEnd() {
        let modeValue = UserDefaults.standard.integer(forKey: "LN_PlaybackMode")
        let mode = PlaybackMode(rawValue: modeValue) ?? .stop
        switch mode {
        case .stop: isPlaying = false; stopTimer()
        case .repeatSingle: seek(to: 0); audioPlayer?.play(); isPlaying = true; startTimer()
        case .sequential: next()
        }
    }

    private func markLessonCompleted(_ id: String) {
        var completed = UserDefaults.standard.stringArray(forKey: "LN_CompletedLessons") ?? []
        if !completed.contains(id) && !id.isEmpty {
            completed.append(id)
            UserDefaults.standard.set(completed, forKey: "LN_CompletedLessons")
            NotificationCenter.default.post(name: .lessonCompleted, object: nil)
        }
    }

    private func indexForTime(_ time: TimeInterval) -> Int {
        guard !lyrics.isEmpty else { return 0 }
        let index = lyrics.lastIndex(where: { $0.time <= time }) ?? 0
        return index
    }
    
    func getLyrics() -> [LyricLine] { return lyrics }
}
