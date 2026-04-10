import Foundation

final class VocabStore: ObservableObject {
    static let shared = VocabStore()

    @Published private(set) var entries: [VocabEntry] = []

    private let key = "LN_VocabEntries"

    private init() {
        load()
    }

    func add(_ entry: VocabEntry) {
        // 同一句英文不重复添加
        guard !entries.contains(where: { $0.english == entry.english }) else { return }
        entries.insert(entry, at: 0)
        save()
        NotificationCenter.default.post(name: .vocabUpdated, object: nil)
    }

    func remove(at offsets: IndexSet) {
        entries.remove(atOffsets: offsets)
        save()
    }

    func contains(english: String) -> Bool {
        entries.contains(where: { $0.english == english })
    }

    private func save() {
        if let data = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let saved = try? JSONDecoder().decode([VocabEntry].self, from: data) else { return }
        entries = saved
    }
}
