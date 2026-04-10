import SwiftUI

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

    var body: some View {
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
        .padding(.vertical, 6)
    }
}
