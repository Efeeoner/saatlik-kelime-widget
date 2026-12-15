import WidgetKit
import SwiftUI

struct WordItem: Codable, Identifiable {
    let id: Int
    let pos: String
    let word: String
    let meaning_tr: String
    let tenses: String
}

struct WordEntry: TimelineEntry {
    let date: Date
    let item: WordItem
}

struct Provider: TimelineProvider {
    private let fallbackWords: [WordItem] = [
        WordItem(
            id: 1,
            pos: "v.",
            word: "confirm",
            meaning_tr: "onaylamak, doğrulamak",
            tenses: "Present: confirms / Past: confirmed / Future: will confirm"
        )
    ]

    func placeholder(in context: Context) -> WordEntry {
        WordEntry(date: Date(), item: loadWords().first ?? fallbackWords[0])
    }

    func getSnapshot(in context: Context, completion: @escaping (WordEntry) -> Void) {
        let words = loadWords()
        completion(WordEntry(date: Date(), item: words.first ?? fallbackWords[0]))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WordEntry>) -> Void) {
        let words = loadWords()
        let calendar = Calendar.current
        let now = Date()

        // Bulunduğumuz saatin başlangıcını al ve önümüzdeki 24 saat için her saat başı bir kayıt üret
        let startOfHour = calendar.date(bySetting: .minute, value: 0, of: now)
            .flatMap { calendar.date(bySetting: .second, value: 0, of: $0) } ?? now

        var entries: [WordEntry] = []
        let totalHours = calendar.component(.hour, from: startOfHour)

        for offset in 0..<24 {
            guard let entryDate = calendar.date(byAdding: .hour, value: offset, to: startOfHour) else { continue }
            let wordIndex = (totalHours + offset) % words.count
            entries.append(WordEntry(date: entryDate, item: words[wordIndex]))
        }

        let timeline = Timeline(entries: entries, policy: .atEnd)
        completion(timeline)
    }

    private func loadWords() -> [WordItem] {
        guard let url = Bundle.main.url(forResource: "words", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([WordItem].self, from: data),
              !decoded.isEmpty else {
            return fallbackWords
        }
        return decoded
    }
}

struct LockScreenWordView: View {
    var entry: Provider.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(entry.item.word)
                    .font(.headline)
                    .fontWeight(.bold)
                    .lineLimit(2)

                Text(entry.item.pos)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Text(entry.item.meaning_tr)
                .font(.caption)
                .lineLimit(2)

            Text(entry.item.tenses)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(3)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

@main
struct HourlyWordWidget: Widget {
    let kind: String = "HourlyWordWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            LockScreenWordView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Saatlik Kelime")
        .description("Kilit ekranında her saat başı yeni bir İngilizce kelime gösterir.")
        .supportedFamilies([.accessoryRectangular])
    }
}