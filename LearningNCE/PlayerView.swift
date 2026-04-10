import SwiftUI

struct PlayerView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var model: PlayerViewModel
    @State private var isScrubbing = false
    @State private var scrubTime: TimeInterval = 0
    @State private var toastMessage: String? = nil
    @State private var pendingVocabLine: LyricLine? = nil

    init(lesson: Lesson, allLessons: [Lesson]) {
        _model = StateObject(wrappedValue: PlayerViewModel(lesson: lesson, allLessons: allLessons))
    }

    var body: some View {
        ZStack {
            // Immersive Background
            MeshGradientBackground()
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Custom Floating Header
                HStack(spacing: 16) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(model.currentLesson.title)
                            .font(.headline)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(model.currentLesson.level)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 16)
                
                // Content area
                VStack(spacing: 0) {
                    // Lyrics Area (Maximized Space)
                    if model.lyrics.isEmpty {
                        VStack {
                            Spacer()
                            Image(systemName: "music.note.list")
                                .font(.system(size: 64))
                                .foregroundStyle(.white.opacity(0.3))
                                .padding(.bottom, 16)
                            Text("No Lyrics Available")
                                .font(.headline)
                                .foregroundStyle(.white.opacity(0.7))
                            Spacer()
                        }
                    } else if model.subtitleMode == .off {
                        VStack {
                            Spacer()
                            Image(systemName: "text.quote")
                                .font(.system(size: 64))
                                .foregroundStyle(.white.opacity(0.3))
                                .padding(.bottom, 16)
                            Text("Subtitles Disabled")
                                .font(.headline)
                                .foregroundStyle(.white.opacity(0.7))
                            Spacer()
                        }
                    } else {
                        GeometryReader { geometry in
                            ScrollViewReader { proxy in
                                ScrollView(showsIndicators: false) {
                                    LazyVStack(alignment: .center, spacing: 32) {
                                        ForEach(Array(model.lyrics.enumerated()), id: \.element.id) { index, line in
                                            LyricLineView(
                                                line: line,
                                                isActive: index == model.currentLineIndex,
                                                mode: model.subtitleMode,
                                                isSaved: VocabStore.shared.contains(english: line.englishText ?? "")
                                            )
                                            .id(line.id)
                                            .onTapGesture {
                                                withAnimation {
                                                    model.seek(to: line.time)
                                                }
                                            }
                                            .onLongPressGesture {
                                                let english = line.englishText ?? ""
                                                guard !english.isEmpty else { return }
                                                pendingVocabLine = line
                                            }
                                        }
                                    }
                                    .padding(.horizontal, 24)
                                    .padding(.vertical, geometry.size.height / 2.2)
                                }
                                .id("\(model.currentLesson.id)-\(model.subtitleMode.rawValue)")
                                .onChange(of: model.currentLineIndex) { _, newIndex in
                                    guard model.lyrics.indices.contains(newIndex) else { return }
                                    withAnimation(.spring(duration: 0.6, bounce: 0.2)) {
                                        proxy.scrollTo(model.lyrics[newIndex].id, anchor: .center)
                                    }
                                }
                            }
                        }
                        .mask(
                            LinearGradient(
                                stops: [
                                    .init(color: .clear, location: 0.0),
                                    .init(color: .black, location: 0.15),
                                    .init(color: .black, location: 0.85),
                                    .init(color: .clear, location: 1.0)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    }
                }
                
                // Floating Bottom Controls
                VStack(spacing: 24) {
                    // Scrubber & Time
                    VStack(spacing: 8) {
                        Slider(
                            value: $scrubTime,
                            in: 0...max(model.duration, 0.1),
                            onEditingChanged: { editing in
                                isScrubbing = editing
                                if !editing {
                                    model.seek(to: scrubTime)
                                }
                            }
                        )
                        .id("slider-\(model.currentLesson.id)")
                        .tint(.white)
                        .scaleEffect(y: 1.2)
                        
                        HStack {
                            Text(formatTime(model.currentTime))
                            Spacer()
                            Text(formatTime(model.duration))
                        }
                        .font(.caption2.monospacedDigit().weight(.bold))
                        .foregroundStyle(.white.opacity(0.5))
                    }
                    .id("controls-\(model.currentLesson.id)")
                    
                    // Main Buttons
                    HStack(spacing: 0) {
                        Menu {
                            Picker("Mode", selection: $model.subtitleMode) {
                                ForEach(SubtitleMode.allCases) { mode in
                                    Text(mode.title).tag(mode)
                                }
                            }
                        } label: {
                            Image(systemName: "quote.bubble")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(model.subtitleMode == .off ? .white.opacity(0.4) : .white)
                                .frame(width: 44, height: 44)
                                .background(Color.white.opacity(0.001))
                                .contentShape(Circle())
                        }

                        Spacer()

                        Button {
                            withAnimation {
                                model.previous()
                            }
                        } label: {
                            Image(systemName: "backward.fill")
                                .font(.system(size: 24))
                                .foregroundStyle(.white)
                                .frame(width: 54, height: 54)
                                .background(Color.white.opacity(0.1), in: Circle())
                        }

                        Spacer()

                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                model.playPause()
                            }
                        } label: {
                            Image(systemName: model.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 32, weight: .black))
                                .foregroundStyle(.black)
                                .frame(width: 74, height: 74)
                                .background(.white, in: Circle())
                                .shadow(color: .white.opacity(0.3), radius: 20, y: 0)
                        }

                        Spacer()

                        Button {
                            withAnimation {
                                model.next()
                            }
                        } label: {
                            Image(systemName: "forward.fill")
                                .font(.system(size: 24))
                                .foregroundStyle(.white)
                                .frame(width: 54, height: 54)
                                .background(Color.white.opacity(0.1), in: Circle())
                        }

                        Spacer()
                        
                        Button {
                            withAnimation {
                                model.togglePlaybackMode()
                            }
                        } label: {
                            Image(systemName: model.playbackMode.icon)
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(model.playbackMode == .stop ? .white.opacity(0.4) : .white)
                                .frame(width: 44, height: 44)
                                .background(model.playbackMode != .stop ? Color.white.opacity(0.2) : Color.white.opacity(0.001), in: Circle())
                                .contentShape(Circle())
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .padding(.bottom, 32)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .background(NavigationGestureEnabler())
        .sheet(item: $pendingVocabLine) { line in
            VocabConfirmSheet(
                line: line,
                lessonTitle: model.currentLesson.title,
                lessonLevel: model.currentLesson.level
            ) { confirmed in
                if confirmed {
                    let entry = VocabEntry(
                        english: line.englishText ?? "",
                        chinese: line.chineseText ?? "",
                        lessonTitle: model.currentLesson.title,
                        lessonLevel: model.currentLesson.level
                    )
                    VocabStore.shared.add(entry)
                    showToast("已添加到生词本 ⭐")
                }
            }
            .presentationDetents([.height(240)])
            .presentationDragIndicator(.visible)
        }
        .overlay(alignment: .top) {
            if let msg = toastMessage {
                Text(msg)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.top, 60)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .id(msg)
            }
        }
        .onAppear {
            scrubTime = model.currentTime
        }
        .onChange(of: model.currentTime) { _, newValue in
            if !isScrubbing {
                scrubTime = newValue
            }
        }
        .onChange(of: model.currentLesson.id) { _, _ in
            scrubTime = 0
        }
    }

    private func showToast(_ message: String) {
        withAnimation(.spring()) { toastMessage = message }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation(.easeOut) { toastMessage = nil }
        }
    }

    private func formatTime(_ time: TimeInterval) -> String {
        guard time.isFinite else { return "00:00" }
        let totalSeconds = Int(time)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

// MARK: - Lyric Line View

struct LyricLineView: View {
    let line: LyricLine
    let isActive: Bool
    let mode: SubtitleMode
    var isSaved: Bool = false

    var body: some View {
        VStack(alignment: .center, spacing: 10) {
            if mode == .english || mode == .both {
                if let english = line.englishText {
                    HStack(alignment: .top, spacing: 6) {
                        Text(english)
                            .font(.system(size: isActive ? 30 : 20, weight: .bold, design: .rounded))
                            .foregroundStyle(isActive ? .white : .white.opacity(0.35))
                            .multilineTextAlignment(.center)
                        if isSaved {
                            Image(systemName: "star.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(.yellow.opacity(0.8))
                                .padding(.top, isActive ? 6 : 4)
                        }
                    }
                }
            }

            if mode == .chinese || mode == .both {
                if let chinese = line.chineseText {
                    Text(chinese)
                        .font(.system(size: isActive ? 22 : 16, weight: .semibold))
                        .foregroundStyle(isActive ? .white.opacity(0.9) : .white.opacity(0.25))
                        .multilineTextAlignment(.center)
                }
            }
        }
        .scaleEffect(isActive ? 1.0 : 0.9, anchor: .center)
        .blur(radius: isActive ? 0 : 0.5)
        .animation(.spring(duration: 0.5, bounce: 0.2), value: isActive)
    }
}

// MARK: - Background

struct MeshGradientBackground: View {
    @State private var animate = false
    @Environment(\.scenePhase) private var scenePhase
    
    var body: some View {
        ZStack {
            Color(red: 0.04, green: 0.05, blue: 0.08).ignoresSafeArea()
            
            Circle()
                .fill(Color(red: 0.1, green: 0.3, blue: 0.7).opacity(0.6))
                .blur(radius: 120)
                .offset(x: animate ? -120 : 120, y: animate ? -200 : 100)
            
            Circle()
                .fill(Color(red: 0.4, green: 0.1, blue: 0.5).opacity(0.5))
                .blur(radius: 140)
                .offset(x: animate ? 150 : -100, y: animate ? 250 : -50)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 10).repeatForever(autoreverses: true)) {
                animate.toggle()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                animate = false
            }
        }
    }
}

#Preview {
    PlayerView(lesson: Lesson(
        id: "Preview",
        level: "NCE1",
        title: "Excuse Me!",
        audioURL: URL(fileURLWithPath: "/dev/null"),
        lrcURL: nil
    ), allLessons: [])
}

// MARK: - Navigation Gesture Enabler
// 隐藏导航栏后系统右滑手势会失效，用此恢复
struct NavigationGestureEnabler: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UIViewController {
        let vc = UIViewController()
        vc.view.backgroundColor = .clear
        return vc
    }
    func updateUIViewController(_ vc: UIViewController, context: Context) {
        vc.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
        vc.navigationController?.interactivePopGestureRecognizer?.delegate = nil
    }
}

// MARK: - Vocab Confirm Sheet

struct VocabConfirmSheet: View {
    let line: LyricLine
    let lessonTitle: String
    let lessonLevel: String
    let onConfirm: (Bool) -> Void
    @Environment(\.dismiss) var dismiss

    var alreadySaved: Bool {
        VocabStore.shared.contains(english: line.englishText ?? "")
    }

    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 8) {
                if let english = line.englishText {
                    Text(english)
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.primary)
                }
                if let chinese = line.chineseText {
                    Text(chinese)
                        .font(.system(size: 14))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)

            if alreadySaved {
                Text("已在生词本中")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 12) {
                Button {
                    dismiss()
                    onConfirm(false)
                } label: {
                    Text("取消")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(.systemGray5), in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(.primary)
                }

                Button {
                    dismiss()
                    onConfirm(!alreadySaved)
                } label: {
                    Label(alreadySaved ? "已收藏" : "加入生词本", systemImage: alreadySaved ? "star.fill" : "star")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(alreadySaved ? Color(.systemGray4) : Color.accentColor, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(alreadySaved ? Color.secondary : Color.white)
                }
                .disabled(alreadySaved)
            }
            .padding(.horizontal, 24)
        }
        .padding(.bottom, 16)
    }
}
