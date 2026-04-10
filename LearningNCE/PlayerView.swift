import SwiftUI

struct PlayerView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var model: PlayerViewModel
    @State private var isScrubbing = false
    @State private var scrubTime: TimeInterval = 0

    init(lesson: Lesson) {
        _model = StateObject(wrappedValue: PlayerViewModel(lesson: lesson))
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
                        Text(model.lesson.title)
                            .font(.headline)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(model.lesson.level)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 16)
                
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
                                            mode: model.subtitleMode
                                        )
                                        .id(line.id)
                                        .onTapGesture {
                                            withAnimation {
                                                model.seek(to: line.time)
                                            }
                                        }
                                    }
                                }
                                .padding(.horizontal, 24)
                                .padding(.vertical, geometry.size.height / 2.2)
                            }
                            .onChange(of: model.currentLineIndex) { newIndex in
                                guard model.lyrics.indices.contains(newIndex) else { return }
                                withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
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
                
                // Floating Bottom Controls
                VStack(spacing: 24) {
                    // Scrubber & Time
                    VStack(spacing: 8) {
                        Slider(
                            value: Binding(
                                get: { isScrubbing ? scrubTime : model.currentTime },
                                set: { scrubTime = $0 }
                            ),
                            in: 0...max(model.duration, 0.1),
                            onEditingChanged: { editing in
                                isScrubbing = editing
                                if !editing {
                                    model.seek(to: scrubTime)
                                }
                            }
                        )
                        .tint(.white)
                        .scaleEffect(y: 1.2) // slightly thicker slider
                        
                        HStack {
                            Text(formatTime(model.currentTime))
                            Spacer()
                            Text(formatTime(model.duration))
                        }
                        .font(.caption2.monospacedDigit().weight(.bold))
                        .foregroundStyle(.white.opacity(0.5))
                    }
                    
                    // Main Buttons
                    HStack(spacing: 0) {
                        // Subtitle Mode Menu
                        Menu {
                            ForEach(SubtitleMode.allCases) { mode in
                                Button {
                                    withAnimation {
                                        model.subtitleMode = mode
                                    }
                                } label: {
                                    if model.subtitleMode == mode {
                                        Label(mode.title, systemImage: "checkmark")
                                    } else {
                                        Text(mode.title)
                                    }
                                }
                            }
                        } label: {
                            Image(systemName: "quote.bubble")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(model.subtitleMode == .off ? .white.opacity(0.4) : .white)
                                .frame(width: 50, height: 50)
                        }

                        Spacer()

                        // Play/Pause
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                model.playPause()
                            }
                        } label: {
                            Image(systemName: model.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 36, weight: .black))
                                .foregroundStyle(.black)
                                .frame(width: 80, height: 80)
                                .background(.white, in: Circle())
                                .shadow(color: .white.opacity(0.3), radius: 20, y: 0)
                        }

                        Spacer()
                        
                        // Loop Toggle
                        Button {
                            withAnimation {
                                model.toggleLoop()
                            }
                        } label: {
                            Image(systemName: "repeat")
                                .font(.system(size: 20, weight: model.isLooping ? .bold : .semibold))
                                .foregroundStyle(model.isLooping ? .white : .white.opacity(0.4))
                                .frame(width: 50, height: 50)
                                .background(model.isLooping ? Color.white.opacity(0.2) : Color.clear, in: Circle())
                        }
                    }
                }
                .padding(.horizontal, 32)
                .padding(.top, 16)
                .padding(.bottom, 32)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            scrubTime = model.currentTime
        }
        .onChange(of: model.currentTime) { newValue in
            if !isScrubbing {
                scrubTime = newValue
            }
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
    
    var body: some View {
        VStack(alignment: .center, spacing: 10) {
            if mode == .english || mode == .both {
                if let english = line.englishText {
                    Text(english)
                        .font(.system(size: isActive ? 30 : 20, weight: .bold, design: .rounded))
                        .foregroundStyle(isActive ? .white : .white.opacity(0.35))
                        .multilineTextAlignment(.center)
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
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: isActive)
    }
}

// MARK: - Background

struct MeshGradientBackground: View {
    @State private var animate = false
    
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
    }
}

struct PlayerView_Previews: PreviewProvider {
    static var previews: some View {
        PlayerView(lesson: Lesson(
            id: "Preview",
            level: "NCE1",
            title: "Excuse Me!",
            audioURL: URL(fileURLWithPath: "/dev/null"),
            lrcURL: nil
        ))
    }
}
