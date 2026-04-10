import SwiftUI

struct PlayerView: View {
    @StateObject private var model: PlayerViewModel
    @State private var isScrubbing = false
    @State private var scrubTime: TimeInterval = 0

    init(lesson: Lesson) {
        _model = StateObject(wrappedValue: PlayerViewModel(lesson: lesson))
    }

    var body: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(model.lesson.title)
                    .font(.title2.weight(.semibold))
                Text(model.lesson.level)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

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

                HStack {
                    Text(formatTime(model.currentTime))
                    Spacer()
                    Text(formatTime(model.duration))
                }
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)

                Button(model.isPlaying ? "Pause" : "Play") {
                    model.playPause()
                }
                .buttonStyle(.borderedProminent)
            }

            Divider()

            if model.lyrics.isEmpty {
                Text("No LRC file found for this lesson.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 8) {
                            ForEach(Array(model.lyrics.enumerated()), id: \.element.id) { index, line in
                                Text(line.text.isEmpty ? "-" : line.text)
                                    .foregroundStyle(index == model.currentLineIndex ? .primary : .secondary)
                                    .fontWeight(index == model.currentLineIndex ? .semibold : .regular)
                                    .id(line.id)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .onChange(of: model.currentLineIndex) { newIndex in
                        guard model.lyrics.indices.contains(newIndex) else { return }
                        withAnimation(.easeInOut(duration: 0.2)) {
                            proxy.scrollTo(model.lyrics[newIndex].id, anchor: .center)
                        }
                    }
                }
            }
        }
        .padding()
        .navigationTitle("Player")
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

struct PlayerView_Previews: PreviewProvider {
    static var previews: some View {
        PlayerView(lesson: Lesson(
            id: "Preview",
            level: "NCE",
            title: "Preview",
            audioURL: URL(fileURLWithPath: "/dev/null"),
            lrcURL: nil
        ))
    }
}
