import AVFoundation
import Foundation
import MediaPlayer
import SwiftUI

@MainActor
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
        // 始终更新课程列表（保证上下曲切换正确）
        self.lessons = allLessons
        self.currentIndex = allLessons.firstIndex(where: { $0.id == lesson.id }) ?? 0
        // 同一课正在播放，不打断
        if currentLesson?.id == lesson.id { return }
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

        let artworkImage = makeCoverImage(for: lesson.level)
        let size = artworkImage.size
        nowPlayingInfo[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: size) { _ in artworkImage }

        MPNowPlayingInfoCenter.default().nowPlayingInfo = nowPlayingInfo
    }

    // 每册生成独特渐变封面，缓存避免重复绘制
    private var coverCache: [String: UIImage] = [:]

    private func makeCoverImage(for level: String) -> UIImage {
        if let cached = coverCache[level] { return cached }

        let size = CGSize(width: 600, height: 600)
        let renderer = UIGraphicsImageRenderer(size: size)

        let image = renderer.image { ctx in
            let rect = CGRect(origin: .zero, size: size)
            let cgCtx = ctx.cgContext

            // 每册配色
            let (topColor, bottomColor, label): (UIColor, UIColor, String) = {
                switch level {
                case "NCE1": return (
                    UIColor(red: 0.13, green: 0.59, blue: 0.95, alpha: 1), // 明蓝
                    UIColor(red: 0.05, green: 0.27, blue: 0.68, alpha: 1),
                    "I"
                )
                case "NCE2": return (
                    UIColor(red: 0.18, green: 0.80, blue: 0.60, alpha: 1), // 青绿
                    UIColor(red: 0.03, green: 0.49, blue: 0.38, alpha: 1),
                    "II"
                )
                case "NCE3": return (
                    UIColor(red: 0.75, green: 0.22, blue: 0.95, alpha: 1), // 紫
                    UIColor(red: 0.38, green: 0.05, blue: 0.60, alpha: 1),
                    "III"
                )
                case "NCE4": return (
                    UIColor(red: 0.98, green: 0.45, blue: 0.18, alpha: 1), // 橙
                    UIColor(red: 0.70, green: 0.15, blue: 0.05, alpha: 1),
                    "IV"
                )
                default: return (
                    UIColor(red: 0.4, green: 0.4, blue: 0.5, alpha: 1),
                    UIColor(red: 0.2, green: 0.2, blue: 0.3, alpha: 1),
                    level
                )
                }
            }()

            // 渐变背景
            let colors = [topColor.cgColor, bottomColor.cgColor] as CFArray
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1])!
            cgCtx.drawLinearGradient(gradient,
                                     start: CGPoint(x: 0, y: 0),
                                     end: CGPoint(x: size.width, y: size.height),
                                     options: [])

            // 装饰圆（右上角半透明）
            cgCtx.setFillColor(UIColor.white.withAlphaComponent(0.07).cgColor)
            cgCtx.fillEllipse(in: CGRect(x: 320, y: -80, width: 420, height: 420))
            cgCtx.setFillColor(UIColor.white.withAlphaComponent(0.05).cgColor)
            cgCtx.fillEllipse(in: CGRect(x: -60, y: 300, width: 300, height: 300))

            // "New Concept English" 小标题
            let subtitle = "New Concept English"
            let subtitleAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 28, weight: .medium),
                .foregroundColor: UIColor.white.withAlphaComponent(0.65),
                .kern: 2.0
            ]
            let subtitleSize = subtitle.size(withAttributes: subtitleAttrs)
            subtitle.draw(at: CGPoint(x: (size.width - subtitleSize.width) / 2, y: 160), withAttributes: subtitleAttrs)

            // 册别罗马数字大字
            let labelAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 200, weight: .black),
                .foregroundColor: UIColor.white
            ]
            let labelSize = label.size(withAttributes: labelAttrs)
            label.draw(at: CGPoint(x: (size.width - labelSize.width) / 2,
                                   y: (size.height - labelSize.height) / 2 - 10),
                       withAttributes: labelAttrs)

            // 底部 "NCE" 字样
            let nceAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 36, weight: .bold),
                .foregroundColor: UIColor.white.withAlphaComponent(0.4),
                .kern: 8.0
            ]
            let nceSize = "NCE".size(withAttributes: nceAttrs)
            "NCE".draw(at: CGPoint(x: (size.width - nceSize.width) / 2, y: 430), withAttributes: nceAttrs)
        }

        coverCache[level] = image
        return image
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

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in self.handlePlaybackEnd() }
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
