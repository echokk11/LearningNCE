import SwiftUI
import AVFoundation

struct VocabView: View {
    @ObservedObject private var store = VocabStore.shared

    var body: some View {
        ZStack {
            MeshGradientBackground().ignoresSafeArea()

            if store.entries.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "text.badge.star")
                        .font(.system(size: 64))
                        .foregroundStyle(.white.opacity(0.3))
                    Text("还没有生词")
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.6))
                    Text("长按播放器中的句子即可收藏")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.4))
                }
            } else {
                List {
                    ForEach(store.entries) { entry in
                        VocabRowView(entry: entry)
                            .listRowBackground(Color.white.opacity(0.08))
                            .listRowSeparator(.hidden)
                    }
                    .onDelete(perform: store.remove)
                }
                .scrollContentBackground(.hidden)
                .listStyle(.insetGrouped)
                .environment(\.colorScheme, .dark)
            }
        }
        .navigationTitle("生词本")
        .navigationBarTitleDisplayMode(.large)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            if !store.entries.isEmpty {
                EditButton()
                    .tint(.white)
            }
        }
    }
}

struct VocabRowView: View {
    let entry: VocabEntry
    @State private var isSpeaking = false

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
                Text(entry.english)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                if !entry.chinese.isEmpty {
                    Text(entry.chinese)
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.6))
                }
                HStack(spacing: 4) {
                    Text(entry.lessonLevel)
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.white.opacity(0.15), in: Capsule())
                    Text(entry.lessonTitle)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.4))
                        .lineLimit(1)
                }
                .foregroundStyle(.white.opacity(0.5))
            }

            Spacer()

            Button {
                SpeechService.shared.speak(entry.english)
            } label: {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(width: 40, height: 40)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 6)
    }
}

// MARK: - Speech Service

final class SpeechService: NSObject, AVSpeechSynthesizerDelegate {
    static let shared = SpeechService()

    private let synthesizer = AVSpeechSynthesizer()
    private let voice = AVSpeechSynthesisVoice(language: "en-US")

    private override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String) {
        // 如果正在朗读，先停
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.9 // 稍慢一点，适合学习
        utterance.pitchMultiplier = 1.0
        utterance.postUtteranceDelay = 0.1
        synthesizer.speak(utterance)
    }
}
